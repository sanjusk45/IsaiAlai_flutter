import '../models/album.dart';
import '../models/artist.dart';
import '../models/dashboard_stats.dart';
import '../models/genre.dart';
import '../models/movie.dart';
import '../models/platform_user.dart';
import '../models/playlist.dart';
import '../models/report.dart';
import '../models/search_results.dart';
import '../models/song.dart';
import '../models/user_role.dart';
import 'mock_database.dart';

/// Catalog + admin data source. Implement this against your API to go live.
abstract class MusicService {
  Future<List<Song>> getSongs();

  /// Home → "Load More": next page of the Tamil feed (empty = no more).
  Future<List<Song>> getMoreSongs(int page);
  Future<Song> saveSong(Song song);
  Future<void> deleteSong(String songId);
  Future<void> recordStream(Song song);

  /// Home → Trending Now.
  Future<List<Song>> getTrending();

  /// Home → New Releases (JioSaavn weekly Tamil charts on the real API).
  Future<List<Song>> getNewReleases();

  /// Search beyond the loaded catalog (JioSaavn + server).
  Future<SearchResults> searchRemote(String query);

  /// Artist / album pages loaded from the server (null = use local data).
  Future<ArtistPage?> getArtistPage(String artistIdOrName);
  Future<AlbumPage?> getAlbumPage(String albumId);

  Future<String> getLyrics(Song song);

  Future<List<Movie>> getMovies({String query = ''});
  Future<MovieDetail?> getMovie(String movieId);

  // Super Admin: movies. [fields] use the API names (title, release_year,
  // status, genre, director_name, music_director_name, production_house,
  // poster_url, synopsis, runtime_minutes).
  Future<MovieDetail> createMovie(Map<String, dynamic> fields);
  Future<MovieDetail> importMovieFromSaavn(String albumIdOrUrl, {String status = 'released'});
  Future<MovieDetail> updateMovie(String movieId, Map<String, dynamic> fields);
  Future<void> deleteMovie(String movieId);
  Future<MovieDetail> addMovieCast(String movieId, {required String artistId, required String role, String characterName = ''});
  Future<MovieDetail> removeMovieCast(String movieId, String artistId, String role);
  Future<MovieDetail> addMovieSong(String movieId, Song song);
  Future<MovieDetail> removeMovieSong(String movieId, String songId);

  Future<List<Artist>> getArtists();
  Future<Artist> saveArtist(Artist artist);
  Future<void> deleteArtist(String artistId);

  Future<List<Album>> getAlbums();
  Future<Album> saveAlbum(Album album);
  Future<void> deleteAlbum(String albumId);

  Future<List<Genre>> getGenres();
  Future<Genre> saveGenre(Genre genre);
  Future<void> deleteGenre(String genreId);

  Future<List<Playlist>> getOfficialPlaylists();
  Future<Playlist> saveOfficialPlaylist(Playlist playlist);
  Future<void> deleteOfficialPlaylist(String playlistId);
  Future<void> setPlaylistFeatured(String playlistId, bool featured);

  Future<List<PlatformUser>> getUsers();
  Future<void> setUserRole(String userId, UserRole role);
  Future<void> setUserBanned(String userId, bool banned);
  Future<void> setUserSuspended(String userId, bool suspended);
  Future<void> deleteUser(String userId);

  Future<List<UserReport>> getReports();
  Future<void> submitReport(UserReport report);
  Future<void> setReportStatus(String reportId, ReportStatus status);
  Future<List<ScanLog>> getScanLogs();

  Future<DashboardStats> getDashboardStats();
}

class MockMusicService implements MusicService {
  final MockDatabase _db = MockDatabase.instance;

  void _upsert<T>(List<T> list, T item, bool Function(T) match) {
    final idx = list.indexWhere(match);
    if (idx == -1) {
      list.insert(0, item);
    } else {
      list[idx] = item;
    }
  }

  // ---------- Songs ----------
  @override
  Future<List<Song>> getSongs() async {
    await MockDatabase.latency();
    return List.of(_db.songs);
  }

  @override
  Future<List<Song>> getMoreSongs(int page) async => const []; // demo data is one page

  @override
  Future<Song> saveSong(Song song) async {
    await MockDatabase.latency(400);
    final isNew = !_db.songs.any((s) => s.id == song.id);
    _upsert<Song>(_db.songs, song, (s) => s.id == song.id);
    for (final pl in _db.officialPlaylists) {
      final i = pl.songs.indexWhere((s) => s.id == song.id);
      if (i != -1) pl.songs[i] = song;
    }
    if (isNew) {
      // Every upload goes through the automated scanners.
      _db.scanLogs.insert(
        0,
        ScanLog(
          id: MockDatabase.newId(),
          songTitle: song.title,
          scanType: 'Copyright fingerprint',
          result: ScanResult.passed,
          detail: 'No match found in reference library.',
          scannedAt: DateTime.now(),
        ),
      );
      _db.scanLogs.insert(
        0,
        ScanLog(
          id: '${MockDatabase.newId()}f',
          songTitle: song.title,
          scanType: 'File integrity',
          result: ScanResult.passed,
          detail: 'Audio decoded cleanly (${song.fileSizeMb.toStringAsFixed(1)} MB).',
          scannedAt: DateTime.now(),
        ),
      );
    }
    return song;
  }

  @override
  Future<void> deleteSong(String songId) async {
    await MockDatabase.latency();
    _db.songs.removeWhere((s) => s.id == songId);
    for (final pl in _db.officialPlaylists) {
      pl.songs.removeWhere((s) => s.id == songId);
    }
  }

  @override
  Future<void> recordStream(Song song) async {
    final i = _db.songs.indexWhere((s) => s.id == song.id);
    if (i != -1) _db.songs[i] = _db.songs[i].copyWith(playCount: _db.songs[i].playCount + 1);
    _db.streamsToday++;
    _db.streamsThisMonth++;
  }

  // ---------- Artists ----------
  @override
  Future<List<Artist>> getArtists() async {
    await MockDatabase.latency();
    return List.of(_db.artists);
  }

  @override
  Future<Artist> saveArtist(Artist artist) async {
    await MockDatabase.latency();
    _upsert<Artist>(_db.artists, artist, (a) => a.id == artist.id);
    return artist;
  }

  @override
  Future<void> deleteArtist(String artistId) async {
    await MockDatabase.latency();
    _db.artists.removeWhere((a) => a.id == artistId);
  }

  // ---------- Albums ----------
  @override
  Future<List<Album>> getAlbums() async {
    await MockDatabase.latency();
    return List.of(_db.albums);
  }

  @override
  Future<Album> saveAlbum(Album album) async {
    await MockDatabase.latency();
    _upsert<Album>(_db.albums, album, (a) => a.id == album.id);
    return album;
  }

  @override
  Future<void> deleteAlbum(String albumId) async {
    await MockDatabase.latency();
    _db.albums.removeWhere((a) => a.id == albumId);
  }

  // ---------- Genres ----------
  @override
  Future<List<Genre>> getGenres() async {
    await MockDatabase.latency();
    return List.of(_db.genres);
  }

  @override
  Future<Genre> saveGenre(Genre genre) async {
    await MockDatabase.latency();
    final idx = _db.genres.indexWhere((g) => g.id == genre.id);
    if (idx == -1) {
      _db.genres.add(genre);
    } else {
      final oldName = _db.genres[idx].name;
      _db.genres[idx] = genre;
      // Keep songs pointing at the renamed genre.
      if (oldName != genre.name) {
        for (var i = 0; i < _db.songs.length; i++) {
          if (_db.songs[i].genre == oldName) _db.songs[i] = _db.songs[i].copyWith(genre: genre.name);
        }
      }
    }
    return genre;
  }

  @override
  Future<void> deleteGenre(String genreId) async {
    await MockDatabase.latency();
    _db.genres.removeWhere((g) => g.id == genreId);
  }

  // ---------- Official playlists ----------
  @override
  Future<List<Playlist>> getOfficialPlaylists() async {
    await MockDatabase.latency();
    return List.of(_db.officialPlaylists);
  }

  @override
  Future<Playlist> saveOfficialPlaylist(Playlist playlist) async {
    await MockDatabase.latency();
    _upsert<Playlist>(_db.officialPlaylists, playlist, (p) => p.id == playlist.id);
    return playlist;
  }

  @override
  Future<void> deleteOfficialPlaylist(String playlistId) async {
    await MockDatabase.latency();
    _db.officialPlaylists.removeWhere((p) => p.id == playlistId);
  }

  @override
  Future<void> setPlaylistFeatured(String playlistId, bool featured) async {
    await MockDatabase.latency(150);
    for (final p in _db.officialPlaylists) {
      if (p.id == playlistId) p.isFeatured = featured;
    }
  }

  // ---------- Users ----------
  @override
  Future<List<PlatformUser>> getUsers() async {
    await MockDatabase.latency();
    return _db.accounts.map((a) => a.user).toList();
  }

  Future<void> _updateUser(String userId, PlatformUser Function(PlatformUser) update) async {
    await MockDatabase.latency(150);
    for (final acc in _db.accounts) {
      if (acc.user.id == userId) acc.user = update(acc.user);
    }
  }

  @override
  Future<void> setUserRole(String userId, UserRole role) => _updateUser(userId, (u) => u.copyWith(role: role));

  @override
  Future<void> setUserBanned(String userId, bool banned) => _updateUser(userId, (u) => u.copyWith(isBanned: banned));

  @override
  Future<void> setUserSuspended(String userId, bool suspended) =>
      _updateUser(userId, (u) => u.copyWith(isSuspended: suspended));

  @override
  Future<void> deleteUser(String userId) async {
    await MockDatabase.latency();
    _db.accounts.removeWhere((a) => a.user.id == userId);
  }

  // ---------- Reports & scans ----------
  @override
  Future<List<UserReport>> getReports() async {
    await MockDatabase.latency();
    return List.of(_db.reports);
  }

  @override
  Future<void> submitReport(UserReport report) async {
    await MockDatabase.latency();
    _db.reports.insert(0, report);
  }

  @override
  Future<void> setReportStatus(String reportId, ReportStatus status) async {
    await MockDatabase.latency(150);
    final i = _db.reports.indexWhere((r) => r.id == reportId);
    if (i != -1) _db.reports[i] = _db.reports[i].copyWith(status: status);
  }

  @override
  Future<List<ScanLog>> getScanLogs() async {
    await MockDatabase.latency();
    return List.of(_db.scanLogs);
  }

  // ---------- Dashboard ----------
  @override
  Future<DashboardStats> getDashboardStats() async {
    await MockDatabase.latency();
    final storage = _db.songs.fold<double>(0, (sum, s) => sum + s.fileSizeMb);
    return DashboardStats(
      totalUsers: _db.accounts.length,
      totalSongs: _db.songs.length,
      streamsToday: _db.streamsToday,
      streamsThisMonth: _db.streamsThisMonth,
      storageUsedMb: storage,
      storageQuotaMb: 10240,
    );
  }

  // ---------- Live-only features (offline answers) ----------
  @override
  Future<List<Song>> getTrending() async {
    final list = List.of(_db.songs)..sort((a, b) => b.playCount.compareTo(a.playCount));
    return list.take(6).toList();
  }

  @override
  Future<List<Song>> getNewReleases() async => const [];

  @override
  Future<SearchResults> searchRemote(String query) async => const SearchResults([], [], []);

  @override
  Future<ArtistPage?> getArtistPage(String artistIdOrName) async => null;

  @override
  Future<AlbumPage?> getAlbumPage(String albumId) async => null;

  @override
  Future<String> getLyrics(Song song) async => song.lyrics;

  Movie _movieFromAlbum(Album a) => Movie(
        id: 'mv_${a.id}',
        title: a.title,
        releaseYear: a.releaseYear,
        musicDirectorName: a.artist,
        productionHouse: a.label,
        posterUrl: a.coverUrl,
        songCount: _db.songs.where((s) => s.album == a.title).length,
      );

  @override
  Future<List<Movie>> getMovies({String query = ''}) async {
    await MockDatabase.latency();
    final q = query.toLowerCase();
    return _db.albums
        .map(_movieFromAlbum)
        .where((m) => q.isEmpty || m.title.toLowerCase().contains(q) || m.musicDirectorName.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => (b.releaseYear ?? 0).compareTo(a.releaseYear ?? 0));
  }

  @override
  Future<MovieDetail?> getMovie(String movieId) async {
    await MockDatabase.latency();
    for (final a in _db.albums) {
      if ('mv_${a.id}' == movieId) {
        return MovieDetail(_movieFromAlbum(a), const [], _db.songs.where((s) => s.album == a.title).toList());
      }
    }
    return null;
  }

  // Demo data builds movies from albums, so editing needs the real server.
  Never _needsServer() => throw UnsupportedError('Managing movies needs the SoundWave server (demo mode is read-only).');

  @override
  Future<MovieDetail> createMovie(Map<String, dynamic> fields) async => _needsServer();
  @override
  Future<MovieDetail> importMovieFromSaavn(String albumIdOrUrl, {String status = 'released'}) async => _needsServer();
  @override
  Future<MovieDetail> updateMovie(String movieId, Map<String, dynamic> fields) async => _needsServer();
  @override
  Future<void> deleteMovie(String movieId) async => _needsServer();
  @override
  Future<MovieDetail> addMovieCast(String movieId, {required String artistId, required String role, String characterName = ''}) async =>
      _needsServer();
  @override
  Future<MovieDetail> removeMovieCast(String movieId, String artistId, String role) async => _needsServer();
  @override
  Future<MovieDetail> addMovieSong(String movieId, Song song) async => _needsServer();
  @override
  Future<MovieDetail> removeMovieSong(String movieId, String songId) async => _needsServer();
}
