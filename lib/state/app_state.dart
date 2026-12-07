import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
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
import '../models/spatial_settings.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';
import '../services/library_storage.dart';
import '../services/music_service.dart';

export '../models/search_results.dart';

enum PlaybackRepeat { off, all, one }

/// App-wide state. Holds no seed data of its own: everything is loaded
/// through [MusicService], [AuthService] and [LibraryStorage].
class AppState extends ChangeNotifier {
  AppState({MusicService? musicService, AuthService? authService, LibraryStorage? libraryStorage})
      : _music = musicService ?? MockMusicService(),
        _auth = authService ?? MockAuthService(),
        _storage = libraryStorage ?? SharedPrefsLibraryStorage() {
    _storage.attach(songLookup: songById, artistLookup: artistById);
    _loadSpatialSettings();
    _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) _onTrackCompleted();
      notifyListeners();
    });
    _player.positionStream.listen((pos) {
      if (_loadedSongId != currentSong?.id) return; // still loading a new song
      // An 8D stream starts at the second it was opened from.
      _currentPosition = _streamOffset + pos;
      notifyListeners();
    });
    _player.playbackEventStream.listen((_) {}, onError: (Object e, StackTrace st) {
      debugPrint('Playback stream error: $e');
      // A song that had loaded broke mid-play (network drop, expired link):
      // move on instead of stopping. Load failures are handled in _loadCurrent.
      if (currentSong != null && _loadedSongId == currentSong!.id) _skipBrokenSong(_loadToken);
    });
  }

  final MusicService _music;
  final AuthService _auth;
  final LibraryStorage _storage;
  final AudioPlayer _player = AudioPlayer();
  final Random _random = Random();
  AudioPlayer get player => _player;

  static const List<String> audioQualityOptions = ['Low (24 kbps)', 'Normal (96 kbps)', 'High (160 kbps)'];
  static const List<String> reportTypes = ['Broken audio', 'Wrong lyrics', 'Wrong metadata', 'Copyright issue', 'Other'];

  // =====================================================================
  // Startup
  // =====================================================================
  Future<void>? _bootstrapFuture;
  bool _bootstrapped = false;
  bool get isBootstrapped => _bootstrapped;

  /// Restores the saved session and loads the catalog. Safe to call repeatedly.
  Future<void> bootstrap() => _bootstrapFuture ??= _doBootstrap();

  Future<void> _doBootstrap() async {
    final user = await _auth.restoreSession();
    if (user != null) await _onSignedIn(user);
    await loadCatalog();
    _bootstrapped = true;
    notifyListeners();
  }

  // =====================================================================
  // Auth
  // =====================================================================
  PlatformUser? _account;
  PlatformUser? get account => _account;
  bool get isLoggedIn => _account != null;
  UserRole get accountRole => _account?.role ?? UserRole.user;
  bool get isAdminAccount => accountRole == UserRole.admin;

  /// Admins can preview the app as a regular user; others are always "user".
  UserRole _viewRole = UserRole.user;
  UserRole get currentRole => _viewRole;

  void toggleRole() {
    if (!isAdminAccount) return;
    _viewRole = _viewRole == UserRole.admin ? UserRole.user : UserRole.admin;
    notifyListeners();
  }

  UserProfile? get profile {
    final a = _account;
    if (a == null) return null;
    return UserProfile(id: a.id, name: a.name, email: a.email, avatarUrl: a.avatarUrl, bio: a.bio, role: a.role);
  }

  Future<void> _onSignedIn(PlatformUser user) async {
    _account = user;
    _viewRole = user.role == UserRole.admin ? UserRole.admin : UserRole.user;
    _library = await _storage.load(user.id) ?? LibraryData();
    _extraSongs.addAll(_library.knownSongs);
    _extraArtists.addAll(_library.knownArtists);
    _applySettings();
    notifyListeners();
  }

  /// Throws [AuthException] with a user-facing message on failure.
  Future<void> login(String email, String password) async {
    final user = await _auth.login(email, password);
    await _onSignedIn(user);
    if (_allSongs.isEmpty) await loadCatalog();
  }

  Future<void> signUp({required String name, required String phone, required String email, required String password}) =>
      _auth.signUp(name: name, phone: phone, email: email, password: password);

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordReset(email);

  Future<void> logout() async {
    cancelSleepTimer();
    await _player.stop();
    _queue = [];
    _originalQueue = [];
    _queueIndex = -1;
    _currentPosition = Duration.zero;
    _account = null;
    _viewRole = UserRole.user;
    _library = LibraryData();
    await _auth.logout();
    notifyListeners();
  }

  /// The server ended the session (signed out elsewhere, banned...).
  void handleSessionExpired() {
    if (_account == null) return;
    _player.stop();
    _account = null;
    _viewRole = UserRole.user;
    _library = LibraryData();
    notifyListeners();
  }

  Future<void> updateProfile({required String name, required String bio, String? avatarUrl}) async {
    final a = _account;
    if (a == null) return;
    _account = await _auth.updateProfile(a.id, name: name, bio: bio, avatarUrl: avatarUrl ?? a.avatarUrl);
    notifyListeners();
  }

  // =====================================================================
  // Catalog
  // =====================================================================
  List<Song> _allSongs = [];
  List<Artist> _artists = [];
  List<Album> _albums = [];
  List<Genre> _genres = [];
  List<Playlist> _officialPlaylists = [];
  List<Song> _trending = [];
  List<Song> _newReleases = [];

  /// Songs / artists / albums met outside the main catalog (search results,
  /// JioSaavn pages, the user's library), so they can be found by id.
  final Map<String, Song> _extraSongs = {};
  final Map<String, Artist> _extraArtists = {};
  final Map<String, Album> _extraAlbums = {};
  bool _catalogLoading = false;
  String? _catalogError;

  List<Song> get allSongs => _allSongs;
  List<Artist> get artists => _artists;
  List<Album> get albums => _albums;
  List<Genre> get genres => _genres;
  List<Playlist> get officialPlaylists => _officialPlaylists;
  List<Playlist> get featuredPlaylists => _officialPlaylists.where((p) => p.isFeatured).toList();
  bool get catalogLoading => _catalogLoading;
  String? get catalogError => _catalogError;

  Future<void> loadCatalog() async {
    _catalogLoading = true;
    _catalogError = null;
    notifyListeners();
    // Optional extras load alongside, but nobody waits for them: Home (and
    // the splash) open as soon as the songs are in; these rows fill in after.
    _loadHomeExtras();
    try {
      final results = await Future.wait([
        _music.getSongs(),
        _music.getArtists(),
        _music.getAlbums(),
        _music.getGenres(),
        _music.getOfficialPlaylists(),
      ]);
      _allSongs = results[0] as List<Song>;
      _feedPage = 1;
      _feedHasMore = true;
      _artists = results[1] as List<Artist>;
      _albums = results[2] as List<Album>;
      _genres = results[3] as List<Genre>;
      _officialPlaylists = results[4] as List<Playlist>;
      _syncQueueWithCatalog();
    } catch (e) {
      _catalogError = 'Could not load music. Pull to retry.';
      debugPrint('Catalog load failed: $e');
    } finally {
      _catalogLoading = false;
      notifyListeners();
    }
  }

  /// Trending + New Releases (JioSaavn charts). A failure only hides those rows.
  Future<void> _loadHomeExtras() async {
    final extras = await Future.wait([
      _music.getTrending().catchError((Object _) => <Song>[]),
      _music.getNewReleases().catchError((Object _) => <Song>[]),
    ]);
    _trending = extras[0];
    _newReleases = extras[1];
    _remember(_trending);
    _remember(_newReleases);
    notifyListeners();
  }

  Song? songById(String id) {
    for (final s in _allSongs) {
      if (s.id == id) return s;
    }
    return _extraSongs[id];
  }

  Artist? artistById(String id) {
    for (final a in _artists) {
      if (a.id == id) return a;
    }
    return _extraArtists[id];
  }

  Album? albumById(String id) {
    for (final a in _albums) {
      if (a.id == id) return a;
    }
    return _extraAlbums[id];
  }

  void _remember(Iterable<Song> songs) {
    for (final s in songs) {
      if (!_allSongs.contains(s)) _extraSongs[s.id] = s;
    }
  }

  List<Song> get newReleases => _newReleases;

  /// Search on the server (JioSaavn + Super Admin catalog).
  Future<SearchResults> searchRemote(String query) async {
    final r = await _music.searchRemote(query);
    _remember(r.songs);
    for (final a in r.artists) {
      _extraArtists.putIfAbsent(a.id, () => a);
    }
    for (final a in r.albums) {
      _extraAlbums.putIfAbsent(a.id, () => a);
    }
    return r;
  }

  /// Artist page from the server; null when only local data exists.
  Future<ArtistPage?> loadArtistPage(String artistIdOrName) async {
    final page = await _music.getArtistPage(artistIdOrName);
    if (page != null) {
      _remember(page.songs);
      _extraArtists[page.artist.id] = page.artist;
      for (final a in page.albums) {
        _extraAlbums.putIfAbsent(a.id, () => a);
      }
    }
    return page;
  }

  Future<AlbumPage?> loadAlbumPage(String albumId) async {
    final page = await _music.getAlbumPage(albumId);
    if (page != null) {
      _remember(page.songs);
      _extraAlbums[page.album.id] = page.album;
    }
    return page;
  }

  Future<String> lyricsFor(Song song) async {
    if (song.lyrics.isNotEmpty) return song.lyrics;
    return _music.getLyrics(song);
  }

  Future<List<Movie>> loadMovies({String query = ''}) => _music.getMovies(query: query);

  Future<MovieDetail?> loadMovie(String movieId) async {
    final m = await _music.getMovie(movieId);
    if (m != null) _remember(m.songs);
    return m;
  }

  // Super Admin: movies (Studio > Movies).
  Future<MovieDetail> createMovie(Map<String, dynamic> fields) => _music.createMovie(fields);
  Future<MovieDetail> importMovieFromSaavn(String albumIdOrUrl, {String status = 'released'}) =>
      _music.importMovieFromSaavn(albumIdOrUrl, status: status);
  Future<MovieDetail> updateMovie(String movieId, Map<String, dynamic> fields) => _music.updateMovie(movieId, fields);
  Future<void> deleteMovie(String movieId) => _music.deleteMovie(movieId);
  Future<MovieDetail> addMovieCast(String movieId, {required String artistId, required String role, String characterName = ''}) =>
      _music.addMovieCast(movieId, artistId: artistId, role: role, characterName: characterName);
  Future<MovieDetail> removeMovieCast(String movieId, String artistId, String role) =>
      _music.removeMovieCast(movieId, artistId, role);
  Future<MovieDetail> addMovieSong(String movieId, Song song) => _music.addMovieSong(movieId, song);
  Future<MovieDetail> removeMovieSong(String movieId, String songId) => _music.removeMovieSong(movieId, songId);

  /// First artist profile credited on [song], if any.
  Artist? artistForSong(Song song) {
    for (final a in _artists) {
      if (song.artist.toLowerCase().contains(a.name.toLowerCase())) return a;
    }
    return null;
  }

  Album? albumForSong(Song song) {
    for (final a in _albums) {
      if (a.title.toLowerCase() == song.album.toLowerCase()) return a;
    }
    return null;
  }

  List<Song> songsByArtist(Artist artist) =>
      _allSongs.where((s) => s.artist.toLowerCase().contains(artist.name.toLowerCase())).toList();

  List<Song> songsByAlbum(Album album) =>
      _allSongs.where((s) => s.album.toLowerCase() == album.title.toLowerCase()).toList();

  List<Album> albumsByArtist(Artist artist) =>
      _albums.where((a) => a.artist.toLowerCase().contains(artist.name.toLowerCase())).toList();

  List<Song> songsForGenre(Genre genre) {
    final names = genre.isMood ? genre.includesGenres : [genre.name];
    return _allSongs.where((s) => names.contains(s.genre)).toList();
  }

  List<Song> get trendingSongs {
    if (_trending.isNotEmpty) return _trending;
    final list = List.of(_allSongs)..sort((a, b) => b.playCount.compareTo(a.playCount));
    return list.take(6).toList();
  }

  List<Song> get recentlyPlayed =>
      _library.recentlyPlayedIds.map(songById).whereType<Song>().toList();

  /// "Made for you" mixes built from the genres the user likes most
  /// (falls back to every genre for a brand-new account).
  List<Playlist> get recommendedMixes {
    final counts = <String, int>{};
    for (final id in {..._library.likedSongIds, ..._library.recentlyPlayedIds}) {
      final s = songById(id);
      if (s != null) counts[s.genre] = (counts[s.genre] ?? 0) + 1;
    }
    final genreNames = counts.isEmpty
        ? _genres.where((g) => !g.isMood).map((g) => g.name).toList()
        : (counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!)));
    final mixes = <Playlist>[];
    for (final name in genreNames.take(4)) {
      final songs = _allSongs.where((s) => s.genre == name).toList();
      if (songs.isEmpty) continue;
      mixes.add(Playlist(
        id: 'mix_$name',
        title: '$name Mix',
        description: 'Made for ${_account?.name.split(' ').first ?? 'you'}',
        coverUrl: songs.first.coverUrl,
        songs: songs,
        isOfficial: true,
      ));
    }
    return mixes;
  }

  SearchResults search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const SearchResults([], [], []);
    return SearchResults(
      _allSongs
          .where((s) =>
              s.title.toLowerCase().contains(q) ||
              s.artist.toLowerCase().contains(q) ||
              s.album.toLowerCase().contains(q) ||
              s.genre.toLowerCase().contains(q))
          .toList(),
      _artists.where((a) => a.name.toLowerCase().contains(q)).toList(),
      _albums.where((a) => a.title.toLowerCase().contains(q) || a.artist.toLowerCase().contains(q)).toList(),
    );
  }

  // =====================================================================
  // Personal library (saved on device per user)
  // =====================================================================
  LibraryData _library = LibraryData();

  void _persist() {
    final a = _account;
    if (a != null) _storage.save(a.id, _library);
  }

  Set<String> get likedSongIds => _library.likedSongIds;
  bool isLiked(String id) => _library.likedSongIds.contains(id);
  List<Song> get likedSongs => _library.likedSongIds.map(songById).whereType<Song>().toList();

  void toggleLike(String id) {
    if (!_library.likedSongIds.remove(id)) _library.likedSongIds.add(id);
    _persist();
    notifyListeners();
  }

  bool isFollowing(String artistId) => _library.followedArtistIds.contains(artistId);
  List<Artist> get followedArtists => _library.followedArtistIds.map(artistById).whereType<Artist>().toList();

  void toggleFollow(String artistId) {
    if (!_library.followedArtistIds.remove(artistId)) _library.followedArtistIds.add(artistId);
    _persist();
    notifyListeners();
  }

  bool isDownloaded(String id) => _library.downloadedSongIds.contains(id);
  List<Song> get downloadedSongs => _library.downloadedSongIds.map(songById).whereType<Song>().toList();

  /// Marks a song for offline playback. On Android/iOS the audio is cached to
  /// disk the next time it plays (see [_buildSource]).
  void toggleDownload(String id) {
    if (!_library.downloadedSongIds.remove(id)) _library.downloadedSongIds.add(id);
    _persist();
    notifyListeners();
  }

  void _addToRecent(String id) {
    _library.recentlyPlayedIds
      ..remove(id)
      ..insert(0, id);
    if (_library.recentlyPlayedIds.length > 20) {
      _library.recentlyPlayedIds.removeRange(20, _library.recentlyPlayedIds.length);
    }
    _persist();
  }

  /// The user's own playlists.
  List<Playlist> get playlists => _library.playlists
      .map((p) => Playlist(
            id: p.id,
            title: p.title,
            coverUrl: p.coverUrl,
            songs: p.songIds.map(songById).whereType<Song>().toList(),
          ))
      .toList();

  /// Finds a user, official or mix playlist by id.
  Playlist? playlistById(String id) {
    for (final p in [...playlists, ..._officialPlaylists, ...recommendedMixes]) {
      if (p.id == id) return p;
    }
    return null;
  }

  bool isUserPlaylist(String id) => _library.playlists.any((p) => p.id == id);

  StoredPlaylist? _stored(String id) {
    for (final p in _library.playlists) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _replaceStored(String id, StoredPlaylist Function(StoredPlaylist) update) {
    final i = _library.playlists.indexWhere((p) => p.id == id);
    if (i == -1) return;
    _library.playlists[i] = update(_library.playlists[i]);
    _persist();
    notifyListeners();
  }

  void createPlaylist(String title, {String? coverUrl}) {
    final t = title.trim();
    if (t.isEmpty) return;
    _library.playlists.add(StoredPlaylist(
      id: 'up${DateTime.now().millisecondsSinceEpoch}',
      title: t,
      coverUrl: coverUrl ?? (_allSongs.isNotEmpty ? _allSongs.first.coverUrl : ''),
      songIds: [],
    ));
    _persist();
    notifyListeners();
  }

  void renamePlaylist(String id, String title) {
    if (title.trim().isEmpty) return;
    _replaceStored(id, (p) => StoredPlaylist(id: p.id, title: title.trim(), coverUrl: p.coverUrl, songIds: p.songIds));
  }

  void setPlaylistCover(String id, String coverUrl) =>
      _replaceStored(id, (p) => StoredPlaylist(id: p.id, title: p.title, coverUrl: coverUrl, songIds: p.songIds));

  void deletePlaylist(String id) {
    _library.playlists.removeWhere((p) => p.id == id);
    _persist();
    notifyListeners();
  }

  /// Returns false when the song was already in the playlist.
  bool addSongToPlaylist(String playlistId, Song song) {
    final p = _stored(playlistId);
    if (p == null || p.songIds.contains(song.id)) return false;
    _replaceStored(playlistId, (p) => StoredPlaylist(id: p.id, title: p.title, coverUrl: p.coverUrl, songIds: [...p.songIds, song.id]));
    return true;
  }

  void removeSongFromPlaylist(String playlistId, String songId) => _replaceStored(
        playlistId,
        (p) => StoredPlaylist(id: p.id, title: p.title, coverUrl: p.coverUrl, songIds: p.songIds.where((s) => s != songId).toList()),
      );

  // =====================================================================
  // Settings
  // =====================================================================
  String _audioQuality = audioQualityOptions[2];
  bool _wifiOnlyDownloads = true;
  bool _explicitContent = true;
  bool _pushNotifications = true;
  double _volume = 0.8;

  String get audioQuality => _audioQuality;
  bool get wifiOnlyDownloads => _wifiOnlyDownloads;
  bool get explicitContent => _explicitContent;
  bool get pushNotifications => _pushNotifications;
  double get volume => _volume;

  void _applySettings() {
    final s = _library.settings;
    final q = s['audioQuality'];
    _audioQuality = audioQualityOptions.contains(q) ? q as String : audioQualityOptions[2];
    _wifiOnlyDownloads = s['wifiOnly'] as bool? ?? true;
    _explicitContent = s['explicit'] as bool? ?? true;
    _pushNotifications = s['push'] as bool? ?? true;
    _volume = (s['volume'] as num?)?.toDouble() ?? 0.8;
    _player.setVolume(_volume);
  }

  void _saveSetting(String key, Object value) {
    _library.settings[key] = value;
    _persist();
    notifyListeners();
  }

  void setAudioQuality(String val) {
    if (!audioQualityOptions.contains(val)) return;
    _audioQuality = val;
    _saveSetting('audioQuality', val);
  }

  void toggleWifiOnlyDownloads() {
    _wifiOnlyDownloads = !_wifiOnlyDownloads;
    _saveSetting('wifiOnly', _wifiOnlyDownloads);
  }

  void toggleExplicitContent() {
    _explicitContent = !_explicitContent;
    _saveSetting('explicit', _explicitContent);
  }

  void togglePushNotifications() {
    _pushNotifications = !_pushNotifications;
    _saveSetting('push', _pushNotifications);
  }

  void setVolume(double val) {
    _volume = val.clamp(0.0, 1.0);
    _player.setVolume(_volume);
    _saveSetting('volume', _volume);
  }

  /// Clears cached artwork and cached audio. Downloads stay marked.
  Future<void> clearCache() async {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    if (!kIsWeb) {
      try {
        await AudioPlayer.clearAssetCache();
      } catch (e) {
        debugPrint('Audio cache clear skipped: $e');
      }
    }
  }

  // =====================================================================
  // Sleep timer
  // =====================================================================
  Timer? _sleepTimer;
  DateTime? _sleepAt;
  bool _sleepAtTrackEnd = false;

  bool get sleepTimerActive => _sleepTimer != null || _sleepAtTrackEnd;
  bool get sleepAtTrackEnd => _sleepAtTrackEnd;
  Duration? get sleepRemaining {
    final at = _sleepAt;
    if (at == null) return null;
    final d = at.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  void setSleepTimer(Duration duration) {
    cancelSleepTimer(notify: false);
    _sleepAt = DateTime.now().add(duration);
    _sleepTimer = Timer(duration, () {
      _player.pause();
      cancelSleepTimer();
    });
    notifyListeners();
  }

  void setSleepAtEndOfTrack() {
    cancelSleepTimer(notify: false);
    _sleepAtTrackEnd = true;
    notifyListeners();
  }

  void cancelSleepTimer({bool notify = true}) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepAt = null;
    _sleepAtTrackEnd = false;
    if (notify) notifyListeners();
  }

  // =====================================================================
  // Playback & queue
  // =====================================================================
  List<Song> _queue = [];
  List<Song> _originalQueue = [];
  int _queueIndex = -1;
  bool _shuffle = false;
  PlaybackRepeat _repeatMode = PlaybackRepeat.off;
  Duration _currentPosition = Duration.zero;
  int _loadToken = 0;
  bool _handlingCompletion = false;

  // The load in progress, so a changed 8D setting can restart it.
  bool _loading = false;
  bool _loadAutoplay = true;
  bool _loadIsNewPlay = true;
  bool _loadedIs8d = false;

  /// Songs skipped in a row because they would not play (stops the queue
  /// from spinning forever when the network is down).
  int _failedInARow = 0;

  Song? get currentSong => (_queueIndex >= 0 && _queueIndex < _queue.length) ? _queue[_queueIndex] : null;
  bool get isPlaying => _player.playing;
  bool get isBuffering =>
      _player.processingState == ProcessingState.loading || _player.processingState == ProcessingState.buffering;
  bool get shuffleEnabled => _shuffle;
  PlaybackRepeat get repeatMode => _repeatMode;
  Duration get currentPosition => _currentPosition;

  /// Id of the song whose audio is actually loaded in the player. Differs from
  /// [currentSong] while a new song is still loading (or failed to load).
  String? _loadedSongId;

  /// Real length of the loaded file, falling back to the catalog value.
  Duration get currentDuration {
    final song = currentSong;
    if (song == null) return Duration.zero;
    // A live 8D stream has no reliable length: use the catalog duration.
    final real = _loadedSongId == song.id && !_spatial8d ? _player.duration : null;
    return real ?? song.duration;
  }

  // ---------------------------------------------------------------- feed paging
  int _feedPage = 1;
  bool _feedHasMore = true;
  bool _loadingMore = false;
  bool get canLoadMore => _feedHasMore && !AppConfig.useMock;
  bool get loadingMore => _loadingMore;

  /// Home → "Load More": appends the next page of All Tamil Songs.
  Future<void> loadMoreSongs() async {
    if (_loadingMore || !_feedHasMore) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final more = await _music.getMoreSongs(_feedPage + 1);
      final ids = {for (final s in _allSongs) s.id};
      final fresh = more.where((s) => ids.add(s.id)).toList();
      if (fresh.isEmpty) {
        _feedHasMore = false;
      } else {
        _feedPage++;
        _allSongs = [..._allSongs, ...fresh];
      }
    } catch (e) {
      debugPrint('Load more failed: $e');
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- 8D audio
  /// Orbit presets: seconds on each side.
  static const Map<String, int> orbitSpeeds = SpatialSettings.speeds;
  static const _spatialKey = 'spatial_8d_settings';

  bool _spatial8d = false;
  SpatialSettings _spatial = const SpatialSettings();
  Timer? _spatialReload;

  /// Where the current audio source starts in the song (8D streams start at
  /// the second they were opened from; normal files start at 0).
  Duration _streamOffset = Duration.zero;

  bool get spatial8d => _spatial8d;
  String get orbitSpeed => _spatial.speed;
  SpatialSettings get spatialSettings => _spatial;

  /// 8D needs the server (it processes the audio live with FFmpeg).
  bool get spatial8dAvailable => !AppConfig.useMock || AppConfig.hasApiOverride;

  bool _can8d(Song song) => _spatial8d && spatial8dAvailable && song.audioUrl.startsWith('http');

  Uri _audioUri(Song song, Duration start) {
    if (!_can8d(song)) return Uri.parse(song.audioUrl);
    return Uri.parse('${AppConfig.apiBaseUrl}/api/audio/stream-8d').replace(queryParameters: {
      'url': song.audioUrl,
      'speed': _spatial.speed,
      'punch': _spatial.punch,
      'vocal_center': '${_spatial.vocalCenter}',
      'beat_sync': '${_spatial.beatSync}',
      'surround': '${_spatial.surround}',
      'start': (start.inMilliseconds / 1000).toStringAsFixed(1),
    });
  }

  /// "8D SURROUND" on/off: keeps playing from the same second.
  Future<void> toggle8d() async {
    _spatial8d = !_spatial8d;
    notifyListeners();
    await _reloadAtCurrentPosition();
  }

  /// Home → "8D Tamil Mixes": plays [song] with 8D switched on.
  Future<void> play8d(Song song, List<Song> queue) async {
    _spatial8d = true;
    await playSong(song, queue: queue);
  }

  void setOrbitSpeed(String speed) {
    if (orbitSpeeds.containsKey(speed)) updateSpatial(_spatial.copyWith(speed: speed));
  }

  /// Changes the 8D sound; if it is playing, carries on from the same second.
  void updateSpatial(SpatialSettings settings) {
    if (settings == _spatial) return;
    _spatial = settings;
    _saveSpatialSettings();
    notifyListeners();
    if (_spatial8d) _scheduleSpatialReload();
  }

  /// One-tap preset; also switches 8D on.
  void applySpatialMood(SpatialMood mood) {
    if (_spatial8d && mood.settings == _spatial) return;
    _spatial8d = true;
    _spatial = mood.settings;
    _saveSpatialSettings();
    notifyListeners();
    _scheduleSpatialReload();
  }

  /// Waits a moment so several quick taps restart the audio only once.
  void _scheduleSpatialReload() {
    _spatialReload?.cancel();
    _spatialReload = Timer(const Duration(milliseconds: 350), _reloadAtCurrentPosition);
  }

  Future<void> _saveSpatialSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_spatialKey, jsonEncode(_spatial.toJson()));
    } catch (_) {
      // Storage unavailable: the choice lasts for this run only.
    }
  }

  Future<void> _loadSpatialSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_spatialKey);
      if (raw == null) return;
      _spatial = SpatialSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {
      // Unreadable: keep the defaults.
    }
  }

  Future<void> _reloadAtCurrentPosition() async {
    final song = currentSong;
    if (song == null) return;
    if (_loadedSongId == song.id) {
      await _loadCurrent(start: _currentPosition, autoplay: _player.playing, isNewPlay: false);
    } else if (_loading) {
      // Still loading with the old settings: start again with the new ones.
      await _loadCurrent(start: _currentPosition, autoplay: _loadAutoplay, isNewPlay: _loadIsNewPlay);
    }
  }

  // ---- Where the 8D sound is right now (for the orbit animation) ----
  double _orbitHz = 1 / 16;
  double _orbitOffset = 0;
  double? _songBpm;
  bool _findingBeat = false;

  /// The song being heard is an 8D stream.
  bool get is8dPlaying {
    final song = currentSong;
    return song != null && _loadedSongId == song.id && _loadedIs8d;
  }

  /// Turns around the listener: 0 = front, 0.25 = left, 0.5 = behind, 0.75 =
  /// right. Same formula as the server (spatial_audio.build_filter).
  double get orbitTurn {
    final seconds = (_streamOffset + _player.position).inMilliseconds / 1000;
    return ((seconds - _orbitOffset) * _orbitHz) % 1;
  }

  /// "118 BPM", "Finding the beat…"; null when Beat Sync isn't in use.
  String? get beatSyncStatus {
    if (!_spatial.beatSync || !_spatial8d || currentSong == null) return null;
    if (_findingBeat) return 'Finding the beat…';
    return _songBpm != null ? 'Synced · ${_songBpm!.round()} BPM' : 'No clear beat in this song';
  }

  /// Asks the server how it moves the sound for this song (Beat Sync changes
  /// the speed to match the tempo).
  Future<void> _refreshOrbit(Song song, int token) async {
    _orbitHz = 1 / (2 * orbitSpeeds[_spatial.speed]!);
    _orbitOffset = 0;
    _songBpm = null;
    _findingBeat = _spatial.beatSync;
    if (!_spatial.beatSync) return;
    try {
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/api/audio/8d-orbit').replace(queryParameters: {
        'url': song.audioUrl,
        'speed': _spatial.speed,
        'beat_sync': 'true',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 40));
      if (token != _loadToken) return;
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body) as Map<String, dynamic>;
        _orbitHz = (j['hz'] as num).toDouble();
        _orbitOffset = (j['beat_offset'] as num).toDouble();
        _songBpm = (j['bpm'] as num?)?.toDouble();
      }
    } catch (e) {
      debugPrint('8D orbit info skipped: $e');
    }
    if (token != _loadToken) return;
    _findingBeat = false;
    notifyListeners();
  }

  List<Song> get queue => List.unmodifiable(_queue);
  List<Song> get upNext => _queueIndex < 0 ? const [] : _queue.sublist(_queueIndex + 1);

  Song? get nextSongPreview {
    if (_queue.isEmpty || _queueIndex < 0) return null;
    if (_queueIndex < _queue.length - 1) return _queue[_queueIndex + 1];
    return _repeatMode == PlaybackRepeat.all ? _queue.first : null;
  }

  Song? get previousSongPreview {
    if (_queue.isEmpty || _queueIndex < 0) return null;
    return _queueIndex > 0 ? _queue[_queueIndex - 1] : _queue.last;
  }

  /// Plays [song]. The queue is [queue] when given (e.g. an album), otherwise
  /// the whole catalog.
  /// True when playback was started from Trending Now or a playlist; those
  /// songs get the large card player with artwork.
  bool _cardPlayer = false;
  bool get cardPlayer => _cardPlayer;

  /// Goes up each time the user starts a song (not on next/previous/auto-advance),
  /// so the UI can open the full-screen player.
  int _playerOpenRequests = 0;
  int get playerOpenRequests => _playerOpenRequests;

  Future<void> playSong(Song song, {List<Song>? queue, bool cardPlayer = false}) async {
    _cardPlayer = cardPlayer;
    _playerOpenRequests++;
    final source = List<Song>.of(queue ?? _allSongs);
    if (!source.contains(song)) source.insert(0, song);
    _remember(source);
    _originalQueue = source;
    if (_shuffle) {
      final rest = List<Song>.of(source)..remove(song);
      rest.shuffle(_random);
      _queue = [song, ...rest];
      _queueIndex = 0;
    } else {
      _queue = List.of(source);
      _queueIndex = _queue.indexOf(song);
    }
    await _loadCurrent();
  }

  /// "Play All" / "Shuffle" buttons on album, artist and playlist pages.
  Future<void> playAll(List<Song> songs, {bool shuffle = false, bool cardPlayer = false}) async {
    if (songs.isEmpty) return;
    _shuffle = shuffle;
    final first = shuffle ? songs[_random.nextInt(songs.length)] : songs.first;
    await playSong(first, queue: songs, cardPlayer: cardPlayer);
  }

  AudioSource _buildSource(Song song, {Duration start = Duration.zero}) {
    final uri = _audioUri(song, start);
    final tag = MediaItem(
      id: song.id,
      album: song.album,
      title: song.title,
      artist: song.artist,
      artUri: song.coverUrl.startsWith('http') ? Uri.parse(song.coverUrl) : null,
    );
    final isRemote = uri.scheme == 'http' || uri.scheme == 'https';
    if (!kIsWeb && isRemote && isDownloaded(song.id) && !_can8d(song)) {
      // ignore: experimental_member_use
      return LockCachingAudioSource(uri, tag: tag);
    }
    return AudioSource.uri(uri, tag: tag);
  }

  /// Loads [currentSong] from [start]. [isNewPlay] = false when only the
  /// source changes (8D toggled, 8D seek), so it isn't counted as a new play.
  Future<void> _loadCurrent({Duration start = Duration.zero, bool autoplay = true, bool isNewPlay = true}) async {
    final song = currentSong;
    if (song == null) return;
    final token = ++_loadToken;
    final stream8d = _can8d(song);
    _loading = true;
    _loadAutoplay = autoplay;
    _loadIsNewPlay = isNewPlay;
    if (stream8d) _refreshOrbit(song, token);
    _currentPosition = start;
    _streamOffset = stream8d ? start : Duration.zero;
    _loadedSongId = null;
    notifyListeners();
    try {
      // just_audio_web keeps playing the first song it was given unless the
      // player is shut down in between.
      if (kIsWeb) {
        await _player.stop();
        if (token != _loadToken) return;
      }
      await _player.setAudioSource(
        _buildSource(song, start: start),
        // The 8D stream already begins at [start]; normal files seek there.
        initialPosition: stream8d || start == Duration.zero ? null : start,
      );
      if (token != _loadToken) return; // A newer track was requested meanwhile.
      _loadedSongId = song.id;
      _loadedIs8d = stream8d;
      _loading = false;
      _failedInARow = 0;
      if (autoplay) _player.play();
      if (isNewPlay) {
        _addToRecent(song.id);
        _music.recordStream(song);
      }
    } catch (e) {
      if (token == _loadToken) {
        _loading = false;
        debugPrint('Playback error: $e');
        // Don't leave the player silent on a song that won't load.
        if (autoplay && isNewPlay) _skipBrokenSong(token);
      }
    }
    notifyListeners();
  }

  /// Moves to the next song after the current one failed to load or play.
  Future<void> _skipBrokenSong(int token) async {
    final maxSkips = min(_queue.length - 1, 5);
    if (_failedInARow >= maxSkips) {
      _failedInARow = 0; // give up; the user can press play again
      notifyListeners();
      return;
    }
    _failedInARow++;
    await Future.delayed(const Duration(milliseconds: 800));
    if (token != _loadToken) return; // the user picked another song meanwhile
    if (_queueIndex < _queue.length - 1) {
      _queueIndex++;
    } else if (_repeatMode == PlaybackRepeat.all && _queue.isNotEmpty) {
      _queueIndex = 0;
    } else {
      return;
    }
    await _loadCurrent();
  }

  Future<void> _onTrackCompleted() async {
    if (_handlingCompletion) return;
    _handlingCompletion = true;
    try {
      if (_sleepAtTrackEnd) {
        cancelSleepTimer();
        await _player.pause();
        await _player.seek(Duration.zero);
        return;
      }
      if (_repeatMode == PlaybackRepeat.one) {
        await seekTo(Duration.zero);
        _player.play();
        return;
      }
      final hasNext = _queueIndex < _queue.length - 1 || (_repeatMode == PlaybackRepeat.all && _queue.isNotEmpty);
      if (hasNext) {
        // After a song ends the player still reports "playing", which makes
        // play() a no-op on some devices. Pause first so the next song's
        // play request is really sent.
        await _player.pause();
        _queueIndex = _queueIndex < _queue.length - 1 ? _queueIndex + 1 : 0;
        await _loadCurrent();
      } else {
        await _player.pause();
        await _player.seek(Duration.zero);
      }
    } finally {
      _handlingCompletion = false;
    }
  }

  void togglePlayPause() {
    if (currentSong == null) {
      if (_allSongs.isNotEmpty) playSong(_allSongs.first);
      return;
    }
    if (_player.playing) {
      _player.pause();
    } else if (_loadedSongId != currentSong!.id) {
      // The selected song never finished loading: load it rather than
      // resuming whatever audio was there before.
      _loadCurrent();
    } else {
      if (_player.processingState == ProcessingState.completed) {
        seekTo(Duration.zero).then((_) => _player.play());
      } else {
        _player.play();
      }
    }
    notifyListeners();
  }

  /// A live 8D stream can't jump, so it is reopened from [pos].
  Future<void> seekTo(Duration pos) async {
    final song = currentSong;
    if (song != null && _can8d(song) && _loadedSongId == song.id) {
      await _loadCurrent(start: pos, autoplay: _player.playing, isNewPlay: false);
    } else {
      await _player.seek(pos);
    }
  }

  /// Stops playback and clears the queue, which hides the player bar.
  Future<void> closePlayer() async {
    cancelSleepTimer(notify: false);
    _loadToken++; // ignore any song still loading
    _loading = false;
    _spatialReload?.cancel();
    await _player.stop();
    _queue = [];
    _originalQueue = [];
    _queueIndex = -1;
    _loadedSongId = null;
    _currentPosition = Duration.zero;
    _streamOffset = Duration.zero;
    notifyListeners();
  }

  void nextTrack() {
    if (_queue.isEmpty) return;
    _queueIndex = _queueIndex < _queue.length - 1 ? _queueIndex + 1 : 0;
    _loadCurrent();
  }

  void previousTrack() {
    if (_queue.isEmpty) return;
    // Like most players: restart the song if more than 3 seconds in.
    if (_currentPosition > const Duration(seconds: 3)) {
      seekTo(Duration.zero);
      return;
    }
    _queueIndex = _queueIndex > 0 ? _queueIndex - 1 : _queue.length - 1;
    _loadCurrent();
  }

  void toggleShuffle() {
    final current = currentSong;
    _shuffle = !_shuffle;
    if (current != null) {
      if (_shuffle) {
        final rest = List<Song>.of(_queue)..remove(current);
        rest.shuffle(_random);
        _queue = [current, ...rest];
        _queueIndex = 0;
      } else {
        _queue = List.of(_originalQueue);
        _queueIndex = _queue.indexOf(current);
        if (_queueIndex == -1) {
          _queue.insert(0, current);
          _queueIndex = 0;
        }
      }
    }
    notifyListeners();
  }

  void cycleRepeatMode() {
    _repeatMode = PlaybackRepeat.values[(_repeatMode.index + 1) % PlaybackRepeat.values.length];
    notifyListeners();
  }

  /// Inserts [song] right after the current track.
  void playNext(Song song) {
    _remember([song]);
    if (currentSong == null) {
      playSong(song);
      return;
    }
    _queue.remove(song);
    _queueIndex = _queue.indexOf(currentSong!);
    _queue.insert(_queueIndex + 1, song);
    if (!_originalQueue.contains(song)) _originalQueue.add(song);
    notifyListeners();
  }

  /// [oldIndex]/[newIndex] are positions in [upNext], as given by
  /// ReorderableListView.onReorderItem (newIndex already adjusted).
  void reorderUpNext(int oldIndex, int newIndex) {
    final base = _queueIndex + 1;
    final song = _queue.removeAt(base + oldIndex);
    _queue.insert(base + newIndex, song);
    notifyListeners();
  }

  void removeFromUpNext(int index) {
    final song = _queue.removeAt(_queueIndex + 1 + index);
    _originalQueue.remove(song);
    notifyListeners();
  }

  void playFromUpNext(int index) {
    _queueIndex = _queueIndex + 1 + index;
    _loadCurrent();
  }

  /// Keeps the queue pointing at fresh song data after a catalog reload and
  /// drops songs an admin deleted.
  void _syncQueueWithCatalog() {
    if (_queue.isEmpty) return;
    final current = currentSong;
    _queue = _queue.map((s) => songById(s.id)).whereType<Song>().toList();
    _originalQueue = _originalQueue.map((s) => songById(s.id)).whereType<Song>().toList();
    _queueIndex = current == null ? -1 : _queue.indexOf(current);
    if (current != null && _queueIndex == -1) {
      _player.stop();
      _queue = [];
      _originalQueue = [];
    }
  }

  // =====================================================================
  // Reports (user side)
  // =====================================================================
  Future<void> reportSong(Song song, String type, String message) => _music.submitReport(UserReport(
        id: 'r${DateTime.now().millisecondsSinceEpoch}',
        songId: song.id,
        songTitle: song.title,
        reportedBy: _account?.name ?? 'Anonymous',
        type: type,
        message: message,
        createdAt: DateTime.now(),
      ));

  // =====================================================================
  // Super Admin
  // =====================================================================
  List<PlatformUser> _platformUsers = [];
  List<UserReport> _reports = [];
  List<ScanLog> _scanLogs = [];
  DashboardStats? _stats;
  bool _adminLoading = false;

  List<PlatformUser> get platformUsers => _platformUsers;
  List<UserReport> get reports => _reports;
  List<ScanLog> get scanLogs => _scanLogs;
  DashboardStats? get dashboardStats => _stats;
  bool get adminLoading => _adminLoading;
  int get openReportCount => _reports.where((r) => r.status == ReportStatus.open).length;

  Future<void> loadAdminData() async {
    if (!isAdminAccount) return;
    _adminLoading = true;
    notifyListeners();
    try {
      final r = await Future.wait([_music.getUsers(), _music.getReports(), _music.getScanLogs(), _music.getDashboardStats()]);
      _platformUsers = r[0] as List<PlatformUser>;
      _reports = r[1] as List<UserReport>;
      _scanLogs = r[2] as List<ScanLog>;
      _stats = r[3] as DashboardStats;
    } catch (e) {
      debugPrint('Admin data load failed: $e');
    } finally {
      _adminLoading = false;
      notifyListeners();
    }
  }

  Future<void> _adminAction(Future<void> Function() action, {bool catalog = false}) async {
    if (!isAdminAccount) return;
    await action();
    if (catalog) await loadCatalog();
    await loadAdminData();
  }

  Future<void> saveTrack(Song song) => _adminAction(() => _music.saveSong(song), catalog: true);
  Future<void> deleteTrack(String songId) => _adminAction(() async {
        await _music.deleteSong(songId);
        _library.likedSongIds.remove(songId);
        _library.downloadedSongIds.remove(songId);
        _persist();
      }, catalog: true);

  Future<void> saveArtist(Artist a) => _adminAction(() => _music.saveArtist(a), catalog: true);
  Future<void> deleteArtist(String id) => _adminAction(() => _music.deleteArtist(id), catalog: true);
  Future<void> saveAlbum(Album a) => _adminAction(() => _music.saveAlbum(a), catalog: true);
  Future<void> deleteAlbum(String id) => _adminAction(() => _music.deleteAlbum(id), catalog: true);
  Future<void> saveGenre(Genre g) => _adminAction(() => _music.saveGenre(g), catalog: true);
  Future<void> deleteGenre(String id) => _adminAction(() => _music.deleteGenre(id), catalog: true);
  Future<void> saveOfficialPlaylist(Playlist p) => _adminAction(() => _music.saveOfficialPlaylist(p), catalog: true);
  Future<void> deleteOfficialPlaylist(String id) => _adminAction(() => _music.deleteOfficialPlaylist(id), catalog: true);
  Future<void> setPlaylistFeatured(String id, bool featured) =>
      _adminAction(() => _music.setPlaylistFeatured(id, featured), catalog: true);

  Future<void> setUserRole(String userId, UserRole role) {
    if (userId == _account?.id) return Future.value(); // Never demote yourself.
    return _adminAction(() => _music.setUserRole(userId, role));
  }

  Future<void> toggleUserBan(String userId) {
    if (userId == _account?.id) return Future.value();
    final u = _platformUsers.firstWhere((u) => u.id == userId);
    return _adminAction(() => _music.setUserBanned(userId, !u.isBanned));
  }

  Future<void> toggleUserSuspend(String userId) {
    if (userId == _account?.id) return Future.value();
    final u = _platformUsers.firstWhere((u) => u.id == userId);
    return _adminAction(() => _music.setUserSuspended(userId, !u.isSuspended));
  }

  Future<void> deletePlatformUser(String userId) {
    if (userId == _account?.id) return Future.value();
    return _adminAction(() => _music.deleteUser(userId));
  }

  Future<void> setReportStatus(String reportId, ReportStatus status) =>
      _adminAction(() => _music.setReportStatus(reportId, status));

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _spatialReload?.cancel();
    _player.dispose();
    super.dispose();
  }
}
