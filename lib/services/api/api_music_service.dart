import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/foundation.dart';

import '../../models/album.dart';
import '../../models/artist.dart';
import '../../models/dashboard_stats.dart';
import '../../models/genre.dart';
import '../../models/movie.dart';
import '../../models/platform_user.dart';
import '../../models/playlist.dart';
import '../../models/report.dart';
import '../../models/search_results.dart';
import '../../models/song.dart';
import '../../models/user_role.dart';
import '../music_service.dart';
import 'api_client.dart';
import 'mappers.dart';

/// Catalog, JioSaavn and Super Admin data from the SoundWave API.
class ApiMusicService implements MusicService {
  ApiMusicService([ApiClient? client]) : _api = client ?? ApiClient.instance;

  final ApiClient _api;

  /// Latest server copies, to tell what an edit changed.
  final Map<String, Song> _serverTracks = {};
  final Map<String, Playlist> _officialCache = {};
  Map<String, String> _genreIdsByName = {};

  static Map<String, dynamic> _m(dynamic v) => Map<String, dynamic>.from(v as Map);
  static List<Map<String, dynamic>> _list(dynamic v) => [for (final e in (v as List? ?? const [])) _m(e)];
  static bool _isLocal(String uri) => uri.startsWith('file:') || uri.startsWith('blob:') || uri.startsWith('data:');

  // ======================================================== songs
  @override
  Future<List<Song>> getSongs() => _feedPage(1);

  @override
  Future<List<Song>> getMoreSongs(int page) => _feedPage(page);

  Future<List<Song>> _feedPage(int pageNo) async {
    // Super Admin uploads first, then live JioSaavn Tamil songs.
    final page = _m(await _api.get('/api/tracks/tamil-feed', query: {'page': pageNo, 'limit': 50}));
    if (page['has_more'] == false && pageNo > 1 && _list(page['items']).isEmpty) return const [];
    final songs = ApiMap.songs(page['items']);
    for (final s in songs.where((s) => s.id.startsWith('sb_'))) {
      _serverTracks[s.id] = s;
    }
    return songs;
  }

  @override
  Future<void> recordStream(Song song) async {
    try {
      await _api.post('/api/tracks/${Uri.encodeComponent(song.id)}/play', body: ApiMap.trackRef(song));
    } catch (e) {
      debugPrint('Could not record play: $e');
    }
  }

  @override
  Future<List<Song>> getTrending() async => ApiMap.songs(await _api.get('/api/tracks/trending', query: {'limit': 20}));

  @override
  Future<List<Song>> getNewReleases() async => ApiMap.songs(await _api.get('/api/tracks/new-releases', query: {'limit': 30}));

  @override
  Future<SearchResults> searchRemote(String query) async {
    final j = _m(await _api.get('/api/tracks/search', query: {'q': query, 'limit': 20}));
    return SearchResults(
      ApiMap.songs(j['tracks']),
      _list(j['artists']).map(ApiMap.artist).toList(),
      _list(j['albums']).map(ApiMap.album).toList(),
    );
  }

  @override
  Future<ArtistPage?> getArtistPage(String artistIdOrName) async {
    if (artistIdOrName.startsWith('ar_')) {
      final j = _m(await _api.get('/api/catalog/artists/$artistIdOrName'));
      return ArtistPage(ApiMap.artist(_m(j['artist'])), ApiMap.songs(j['tracks']), _list(j['albums']).map(ApiMap.album).toList());
    }
    final j = _m(await _api.get('/api/tracks/artists/${Uri.encodeComponent(artistIdOrName)}'));
    return ArtistPage(ApiMap.artist(j), ApiMap.songs(j['tracks']), _list(j['albums']).map(ApiMap.album).toList());
  }

  @override
  Future<AlbumPage?> getAlbumPage(String albumId) async {
    if (albumId.startsWith('al_')) {
      final j = _m(await _api.get('/api/catalog/albums/$albumId'));
      return AlbumPage(ApiMap.album(_m(j['album'])), ApiMap.songs(j['tracks']));
    }
    final j = _m(await _api.get('/api/tracks/albums/${Uri.encodeComponent(albumId)}'));
    return AlbumPage(ApiMap.album(j), ApiMap.songs(j['tracks']));
  }

  @override
  Future<String> getLyrics(Song song) async {
    try {
      final j = _m(await _api.get('/api/tracks/${Uri.encodeComponent(song.id)}/lyrics'));
      return (j['lyrics'] ?? '').toString();
    } on ApiException catch (e) {
      if (e.statusCode == 404) return '';
      rethrow;
    }
  }

  // ======================================================== files
  static String _contentType(String name, String kind) {
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    return switch (ext) {
      'mp3' => 'audio/mpeg',
      'm4a' || 'mp4' || 'aac' => 'audio/mp4',
      'wav' => 'audio/wav',
      'ogg' => 'audio/ogg',
      'flac' => 'audio/flac',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => kind == 'audio' ? 'audio/mpeg' : 'image/jpeg',
    };
  }

  /// Bytes of a picked file: file:// (phone), blob: (web) or data: URIs.
  Future<UploadFile> _readPicked(String uri, String field, String kind) async {
    Uint8List bytes;
    String name;
    if (uri.startsWith('data:')) {
      final comma = uri.indexOf(',');
      bytes = base64Decode(uri.substring(comma + 1));
      final mime = uri.substring(5, uri.indexOf(';'));
      return UploadFile(field, kind == 'audio' ? 'upload.mp3' : 'upload.jpg', bytes, mime);
    } else if (uri.startsWith('blob:')) {
      bytes = await _api.fetchBytes(uri);
      name = kind == 'audio' ? 'upload.mp3' : 'upload.jpg';
    } else {
      if (kIsWeb) throw ApiException(400, 'Pick the file again');
      final path = Uri.parse(uri).toFilePath();
      bytes = await File(path).readAsBytes();
      name = path.split(RegExp(r'[\\/]')).last;
    }
    return UploadFile(field, name, bytes, _contentType(name, kind));
  }

  /// Picked images are uploaded first; URLs are used as they are.
  Future<String> _remoteImage(String uri) async {
    if (!_isLocal(uri)) return uri;
    final file = await _readPicked(uri, 'file', 'image');
    final j = _m(await _api.multipart('POST', '/api/admin/uploads/image', {}, [file]));
    return j['url'] as String;
  }

  @override
  Future<Song> saveSong(Song song) async {
    final existing = _serverTracks[song.id];
    if (existing == null) {
      if (!_isLocal(song.audioUrl)) {
        throw ApiException(400, 'Choose an audio file from your device to upload.');
      }
      final files = [await _readPicked(song.audioUrl, 'audio_file', 'audio')];
      final fields = {
        'title': song.title,
        'artist': song.artist,
        'album': song.album,
        'genre': song.genre,
        'duration_seconds': song.duration.inSeconds.toString(),
        'lyrics': song.lyrics,
      };
      if (_isLocal(song.coverUrl)) {
        files.add(await _readPicked(song.coverUrl, 'cover_file', 'image'));
      } else {
        fields['cover_url'] = song.coverUrl;
      }
      return ApiMap.song(_m(await _api.multipart('POST', '/api/admin/upload-track', fields, files)));
    }

    final body = <String, dynamic>{
      'title': song.title,
      'artist': song.artist,
      'album': song.album,
      'genre': song.genre,
      'duration_seconds': song.duration.inSeconds,
      if (song.lyrics.isNotEmpty) 'lyrics': song.lyrics,
      if (!_isLocal(song.coverUrl) && song.coverUrl != existing.coverUrl) 'cover_url': song.coverUrl,
    };
    var saved = ApiMap.song(_m(await _api.patch('/api/admin/tracks/${song.id}', body: body)));
    final files = <UploadFile>[
      if (_isLocal(song.audioUrl)) await _readPicked(song.audioUrl, 'audio_file', 'audio'),
      if (_isLocal(song.coverUrl)) await _readPicked(song.coverUrl, 'cover_file', 'image'),
    ];
    if (files.isNotEmpty) {
      saved = ApiMap.song(_m(await _api.multipart('PUT', '/api/admin/tracks/${song.id}/files', {}, files)));
    }
    _serverTracks[saved.id] = saved;
    return saved;
  }

  @override
  Future<void> deleteSong(String songId) async {
    await _api.delete('/api/admin/tracks/$songId');
    _serverTracks.remove(songId);
  }

  // ======================================================== artists / albums / genres
  @override
  Future<List<Artist>> getArtists() async => _list(await _api.get('/api/catalog/artists', query: {'limit': 200})).map(ApiMap.artist).toList();

  @override
  Future<Artist> saveArtist(Artist artist) async {
    final body = {
      'name': artist.name,
      'photo_url': await _remoteImage(artist.photoUrl),
      'bio': artist.bio,
      'monthly_listeners': artist.monthlyListeners,
    };
    final j = artist.id.startsWith('ar_')
        ? await _api.put('/api/admin/artists/${artist.id}', body: body)
        : await _api.post('/api/admin/artists', body: body);
    return ApiMap.artist(_m(j));
  }

  @override
  Future<void> deleteArtist(String artistId) => _api.delete('/api/admin/artists/$artistId');

  @override
  Future<List<Album>> getAlbums() async => _list(await _api.get('/api/catalog/albums', query: {'limit': 200})).map(ApiMap.album).toList();

  @override
  Future<Album> saveAlbum(Album album) async {
    final body = {
      'title': album.title,
      'artist_name': album.artist,
      'cover_url': await _remoteImage(album.coverUrl),
      'release_year': album.releaseYear > 0 ? album.releaseYear : null,
      'label': album.label,
    };
    final j = album.id.startsWith('al_')
        ? await _api.put('/api/admin/albums/${album.id}', body: body)
        : await _api.post('/api/admin/albums', body: body);
    return ApiMap.album(_m(j));
  }

  @override
  Future<void> deleteAlbum(String albumId) => _api.delete('/api/admin/albums/$albumId');

  @override
  Future<List<Genre>> getGenres() async {
    final rows = _list(await _api.get('/api/catalog/genres'));
    final namesById = {for (final r in rows) r['id'] as String: r['name'] as String};
    _genreIdsByName = {for (final e in namesById.entries) e.value: e.key};
    return rows.map((r) => ApiMap.genre(r, namesById)).toList();
  }

  @override
  Future<Genre> saveGenre(Genre genre) async {
    final body = {
      'name': genre.name,
      'color_value': genre.colorValue,
      'is_mood': genre.isMood,
      'includes_genre_ids': [for (final n in genre.includesGenres) if (_genreIdsByName[n] != null) _genreIdsByName[n]!],
    };
    final exists = _genreIdsByName.containsValue(genre.id);
    final j = exists ? await _api.put('/api/admin/genres/${genre.id}', body: body) : await _api.post('/api/admin/genres', body: body);
    return ApiMap.genre(_m(j), {for (final e in _genreIdsByName.entries) e.value: e.key});
  }

  @override
  Future<void> deleteGenre(String genreId) => _api.delete('/api/admin/genres/$genreId');

  // ======================================================== official playlists
  @override
  Future<List<Playlist>> getOfficialPlaylists() async {
    List<Playlist> lists;
    try {
      // Super Admins see every official playlist (with songs).
      lists = _list(await _api.get('/api/admin/playlists', query: {'limit': 200})).map(ApiMap.playlist).toList();
    } on ApiException catch (e) {
      if (e.statusCode != 401 && e.statusCode != 403) rethrow;
      final featured = _list(await _api.get('/api/catalog/playlists/featured'));
      lists = await Future.wait(featured.map((f) async => ApiMap.playlist(_m(await _api.get('/api/catalog/playlists/${f['id']}')))));
    }
    _officialCache
      ..clear()
      ..addEntries(lists.map((p) => MapEntry(p.id, p)));
    return lists;
  }

  @override
  Future<Playlist> saveOfficialPlaylist(Playlist playlist) async {
    final body = {
      'title': playlist.title,
      'description': playlist.description,
      'cover_url': await _remoteImage(playlist.coverUrl),
      'is_featured': playlist.isFeatured,
      // Official playlists hold Super Admin uploads.
      'track_ids': [for (final s in playlist.songs) if (s.id.startsWith('sb_')) s.id],
    };
    final j = _officialCache.containsKey(playlist.id)
        ? await _api.put('/api/admin/playlists/${playlist.id}', body: body)
        : await _api.post('/api/admin/playlists', body: body);
    return ApiMap.playlist(_m(j));
  }

  @override
  Future<void> deleteOfficialPlaylist(String playlistId) => _api.delete('/api/admin/playlists/$playlistId');

  @override
  Future<void> setPlaylistFeatured(String playlistId, bool featured) async {
    final current = _officialCache[playlistId]?.isFeatured;
    if (current == featured) return;
    await _api.patch('/api/admin/playlists/$playlistId/feature');
  }

  // ======================================================== users
  @override
  Future<List<PlatformUser>> getUsers() async =>
      _list(await _api.get('/api/admin/users', query: {'limit': 200})).map(ApiMap.user).toList();

  @override
  Future<void> setUserRole(String userId, UserRole role) =>
      _api.patch('/api/admin/users/$userId/role', body: {'role': ApiMap.roleName(role)});

  @override
  Future<void> setUserBanned(String userId, bool banned) => _api.patch('/api/admin/users/$userId/ban', body: {'banned': banned});

  @override
  Future<void> setUserSuspended(String userId, bool suspended) =>
      _api.patch('/api/admin/users/$userId/suspend', body: {'suspended': suspended});

  @override
  Future<void> deleteUser(String userId) => _api.delete('/api/admin/users/$userId');

  // ======================================================== reports / scans / dashboard
  @override
  Future<List<UserReport>> getReports() async =>
      _list(await _api.get('/api/admin/reports', query: {'limit': 200})).map(ApiMap.report).toList();

  @override
  Future<void> submitReport(UserReport report) => _api.post('/api/reports', body: {
        'track_id': report.songId,
        'track_title': report.songTitle,
        'type': report.type,
        'message': report.message,
      });

  @override
  Future<void> setReportStatus(String reportId, ReportStatus status) =>
      _api.patch('/api/admin/reports/$reportId', body: {'status': status.name});

  @override
  Future<List<ScanLog>> getScanLogs() async =>
      _list(await _api.get('/api/admin/scan-logs', query: {'limit': 200})).map(ApiMap.scanLog).toList();

  @override
  Future<DashboardStats> getDashboardStats() async => ApiMap.dashboard(_m(await _api.get('/api/admin/dashboard')));

  // ======================================================== movies
  @override
  Future<List<Movie>> getMovies({String query = ''}) async =>
      _list(await _api.get('/api/movies', query: {'q': query, 'limit': 100})).map(ApiMap.movie).toList();

  @override
  Future<MovieDetail?> getMovie(String movieId) async {
    try {
      final j = _m(await _api.get('/api/movies/$movieId'));
      return MovieDetail(ApiMap.movie(_m(j['movie'])), _list(j['cast']).map(ApiMap.cast).toList(), ApiMap.songs(j['tracks']));
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  static const _adminMovies = '/api/admin/movies';

  MovieDetail _detail(dynamic body) {
    final j = _m(body);
    return MovieDetail(ApiMap.movie(_m(j['movie'])), _list(j['cast']).map(ApiMap.cast).toList(), ApiMap.songs(j['tracks']));
  }

  @override
  Future<MovieDetail> createMovie(Map<String, dynamic> fields) async => _detail(await _api.post(_adminMovies, body: fields));

  @override
  Future<MovieDetail> importMovieFromSaavn(String albumIdOrUrl, {String status = 'released'}) async =>
      _detail(await _api.post('$_adminMovies/import-saavn', body: {'album_id_or_url': albumIdOrUrl.trim(), 'status': status}));

  @override
  Future<MovieDetail> updateMovie(String movieId, Map<String, dynamic> fields) async =>
      _detail(await _api.patch('$_adminMovies/$movieId', body: fields));

  @override
  Future<void> deleteMovie(String movieId) => _api.delete('$_adminMovies/$movieId');

  @override
  Future<MovieDetail> addMovieCast(String movieId, {required String artistId, required String role, String characterName = ''}) async =>
      _detail(await _api.post('$_adminMovies/$movieId/cast', body: {
        'artist_id': artistId,
        'role': role,
        'character_name': characterName.trim(),
      }));

  @override
  Future<MovieDetail> removeMovieCast(String movieId, String artistId, String role) async =>
      _detail(await _api.delete('$_adminMovies/$movieId/cast/$artistId', query: {'role': role}));

  @override
  Future<MovieDetail> addMovieSong(String movieId, Song song) async =>
      _detail(await _api.post('$_adminMovies/$movieId/tracks', body: {'track_id': song.id, ...ApiMap.trackRef(song)}));

  @override
  Future<MovieDetail> removeMovieSong(String movieId, String songId) async =>
      _detail(await _api.delete('$_adminMovies/$movieId/tracks/${Uri.encodeComponent(songId)}'));
}
