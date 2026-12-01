import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist.dart';
import '../models/song.dart';

/// A user's own library saved on the device: likes, follows, downloads,
/// recently played, personal playlists and settings. Stored per user id.
class LibraryData {
  Set<String> likedSongIds;
  Set<String> followedArtistIds;
  Set<String> downloadedSongIds;
  List<String> recentlyPlayedIds;
  List<StoredPlaylist> playlists;
  Map<String, dynamic> settings;

  /// Songs/artists the server sent with the library (e.g. liked JioSaavn
  /// songs that are not in the loaded catalog). Not saved on the device.
  Map<String, Song> knownSongs = {};
  Map<String, Artist> knownArtists = {};

  LibraryData({
    Set<String>? likedSongIds,
    Set<String>? followedArtistIds,
    Set<String>? downloadedSongIds,
    List<String>? recentlyPlayedIds,
    List<StoredPlaylist>? playlists,
    Map<String, dynamic>? settings,
  })  : likedSongIds = likedSongIds ?? {},
        followedArtistIds = followedArtistIds ?? {},
        downloadedSongIds = downloadedSongIds ?? {},
        recentlyPlayedIds = recentlyPlayedIds ?? [],
        playlists = playlists ?? [],
        settings = settings ?? {};

  /// Independent copy (used to see what changed since the last sync).
  LibraryData copy() => LibraryData(
        likedSongIds: {...likedSongIds},
        followedArtistIds: {...followedArtistIds},
        downloadedSongIds: {...downloadedSongIds},
        recentlyPlayedIds: [...recentlyPlayedIds],
        playlists: [for (final p in playlists) StoredPlaylist(id: p.id, title: p.title, coverUrl: p.coverUrl, songIds: [...p.songIds])],
        settings: {...settings},
      );

  Map<String, dynamic> toJson() => {
        'liked': likedSongIds.toList(),
        'followed': followedArtistIds.toList(),
        'downloaded': downloadedSongIds.toList(),
        'recent': recentlyPlayedIds,
        'playlists': playlists.map((p) => p.toJson()).toList(),
        'settings': settings,
      };

  factory LibraryData.fromJson(Map<String, dynamic> j) => LibraryData(
        likedSongIds: Set<String>.from(j['liked'] ?? const []),
        followedArtistIds: Set<String>.from(j['followed'] ?? const []),
        downloadedSongIds: Set<String>.from(j['downloaded'] ?? const []),
        recentlyPlayedIds: List<String>.from(j['recent'] ?? const []),
        playlists: ((j['playlists'] ?? const []) as List).map((e) => StoredPlaylist.fromJson(Map<String, dynamic>.from(e))).toList(),
        settings: Map<String, dynamic>.from(j['settings'] ?? const {}),
      );
}

class StoredPlaylist {
  final String id;
  final String title;
  final String coverUrl;
  final List<String> songIds;

  StoredPlaylist({required this.id, required this.title, required this.coverUrl, required this.songIds});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'cover': coverUrl, 'songs': songIds};

  factory StoredPlaylist.fromJson(Map<String, dynamic> j) => StoredPlaylist(
        id: j['id'] as String,
        title: j['title'] as String,
        coverUrl: j['cover'] as String,
        songIds: List<String>.from(j['songs'] ?? const []),
      );
}

abstract class LibraryStorage {
  Future<LibraryData?> load(String userId);
  Future<void> save(String userId, LibraryData data);

  /// Lets a server-backed storage look up full song/artist details by id.
  void attach({required Song? Function(String id) songLookup, required Artist? Function(String id) artistLookup});
}

class SharedPrefsLibraryStorage implements LibraryStorage {
  String _key(String userId) => 'library_$userId';

  @override
  void attach({required Song? Function(String id) songLookup, required Artist? Function(String id) artistLookup}) {}

  @override
  Future<LibraryData?> load(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(userId));
      if (raw == null) return null;
      return LibraryData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(String userId, LibraryData data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(userId), jsonEncode(data.toJson()));
    } catch (_) {
      // Storage unavailable: keep the in-memory copy only.
    }
  }
}
