import 'package:flutter/foundation.dart';

import '../../models/artist.dart';
import '../../models/song.dart';
import '../library_storage.dart';
import 'api_client.dart';
import 'mappers.dart';

/// The user's library kept on the server (/api/library).
///
/// The app changes its library in memory and calls [save]; this class works
/// out what changed since the last sync and sends only those changes, one
/// save at a time, so taps stay instant even on slow networks.
class ApiLibraryStorage implements LibraryStorage {
  ApiLibraryStorage([ApiClient? client]) : _api = client ?? ApiClient.instance;

  final ApiClient _api;
  Song? Function(String id) _songLookup = (_) => null;
  Artist? Function(String id) _artistLookup = (_) => null;

  LibraryData? _synced;
  String? _userId;
  Future<void> _queue = Future.value();

  /// Playlists created in the app before the server gave them an id.
  final Map<String, String> _serverIds = {};

  static Map<String, dynamic> _m(dynamic v) => Map<String, dynamic>.from(v as Map);
  static List<Map<String, dynamic>> _list(dynamic v) => [for (final e in (v as List? ?? const [])) _m(e)];

  static const _qualityToApi = {'Low (24 kbps)': 'low', 'Normal (96 kbps)': 'normal', 'High (160 kbps)': 'high'};

  @override
  void attach({required Song? Function(String id) songLookup, required Artist? Function(String id) artistLookup}) {
    _songLookup = songLookup;
    _artistLookup = artistLookup;
  }

  @override
  Future<LibraryData?> load(String userId) async {
    try {
      final results = await Future.wait([
        _api.get('/api/library/likes', query: {'limit': 200}),
        _api.get('/api/library/follows', query: {'limit': 200}),
        _api.get('/api/library/downloads', query: {'limit': 200}),
        _api.get('/api/library/history', query: {'limit': 20}),
        _api.get('/api/library/playlists', query: {'limit': 200}),
        _api.get('/api/library/settings'),
      ]);
      final liked = ApiMap.songs(results[0]);
      final follows = _list(results[1]);
      final downloads = ApiMap.songs(results[2]);
      final history = ApiMap.songs(results[3]);
      final playlistsMeta = _list(results[4]);
      final settings = _m(results[5]);

      final playlists = await Future.wait(playlistsMeta.map((p) async => _m(await _api.get('/api/library/playlists/${p['id']}'))));

      final data = LibraryData(
        likedSongIds: {for (final s in liked) s.id},
        followedArtistIds: {for (final f in follows) f['artist_id'] as String},
        downloadedSongIds: {for (final s in downloads) s.id},
        recentlyPlayedIds: [for (final s in history) s.id],
        playlists: [
          for (final p in playlists)
            StoredPlaylist(
              id: p['id'] as String,
              title: p['title'] as String,
              coverUrl: (p['cover_url'] ?? '') as String,
              songIds: [for (final s in _list(p['songs'])) s['track_id'] as String],
            ),
        ],
        settings: {
          'audioQuality': _qualityToApi.entries
              .firstWhere((e) => e.value == settings['audio_quality'], orElse: () => _qualityToApi.entries.last)
              .key,
          'wifiOnly': settings['wifi_only_downloads'] == true,
          'explicit': settings['explicit_content'] == true,
          'push': settings['push_notifications'] == true,
          'volume': (settings['volume'] as num? ?? 0.8).toDouble(),
        },
      );
      for (final s in [...liked, ...downloads, ...history]) {
        data.knownSongs[s.id] = s;
      }
      for (final p in playlists) {
        for (final s in _list(p['songs'])) {
          final song = ApiMap.song(s);
          data.knownSongs[song.id] = song;
        }
      }
      for (final f in follows) {
        final id = f['artist_id'] as String;
        data.knownArtists[id] = Artist(id: id, name: (f['name'] ?? '') as String, photoUrl: (f['photo_url'] ?? '') as String);
      }
      _userId = userId;
      _synced = data.copy();
      _serverIds.clear();
      return data;
    } catch (e) {
      debugPrint('Library load failed: $e');
      return null;
    }
  }

  @override
  Future<void> save(String userId, LibraryData data) {
    final snapshot = data.copy();
    // Run saves one after another so changes reach the server in order.
    _queue = _queue.then((_) => _push(userId, snapshot)).catchError((Object e) {
      debugPrint('Library sync failed: $e');
    });
    return _queue;
  }

  Map<String, dynamic> _ref(String id) {
    final s = _songLookup(id);
    return s == null ? {} : ApiMap.trackRef(s);
  }

  String _sid(String playlistId) => _serverIds[playlistId] ?? playlistId;

  Future<void> _push(String userId, LibraryData now) async {
    if (_userId != userId || _synced == null) return;
    final before = _synced!;

    // Likes / downloads / follows are toggles on the server. ``before`` is the
    // synced state and is updated after every accepted request, so a failure
    // part-way never makes the next sync toggle something twice.
    Future<void> toggleAll(Set<String> was, Set<String> want, Future<void> Function(String id) send) async {
      for (final id in want.difference(was).union(was.difference(want)).toList()) {
        await send(id);
        if (!was.remove(id)) was.add(id);
      }
    }

    await toggleAll(before.likedSongIds, now.likedSongIds,
        (id) => _api.post('/api/library/likes/${Uri.encodeComponent(id)}', body: _ref(id)));
    await toggleAll(before.downloadedSongIds, now.downloadedSongIds,
        (id) => _api.post('/api/library/downloads/${Uri.encodeComponent(id)}', body: _ref(id)));
    await toggleAll(before.followedArtistIds, now.followedArtistIds, (id) {
      final a = _artistLookup(id);
      return _api.post('/api/library/follows/${Uri.encodeComponent(id)}', body: {'name': a?.name ?? '', 'photo_url': a?.photoUrl ?? ''});
    });

    // Playlists.
    final oldById = {for (final p in before.playlists) p.id: p};
    final newById = {for (final p in now.playlists) p.id: p};
    for (final p in before.playlists.where((p) => !newById.containsKey(p.id)).toList()) {
      await _api.delete('/api/library/playlists/${_sid(p.id)}');
      before.playlists.removeWhere((x) => x.id == p.id);
    }
    for (final p in now.playlists) {
      final old = oldById[p.id];
      if (old == null) {
        if (!_serverIds.containsKey(p.id)) {
          final created = _m(await _api.post('/api/library/playlists', body: {'title': p.title, 'cover_url': p.coverUrl}));
          _serverIds[p.id] = created['id'] as String;
        }
        final added = <String>[];
        for (final sid in p.songIds) {
          await _api.post('/api/library/playlists/${_sid(p.id)}/songs', body: {'track_id': sid, ..._ref(sid)});
          added.add(sid);
        }
        before.playlists.add(StoredPlaylist(id: p.id, title: p.title, coverUrl: p.coverUrl, songIds: added));
        continue;
      }
      if (old.title != p.title || old.coverUrl != p.coverUrl) {
        await _api.patch('/api/library/playlists/${_sid(p.id)}', body: {'title': p.title, 'cover_url': p.coverUrl});
      }
      for (final sid in old.songIds.where((s) => !p.songIds.contains(s))) {
        await _api.delete('/api/library/playlists/${_sid(p.id)}/songs/${Uri.encodeComponent(sid)}');
      }
      for (final sid in p.songIds.where((s) => !old.songIds.contains(s))) {
        await _api.post('/api/library/playlists/${_sid(p.id)}/songs', body: {'track_id': sid, ..._ref(sid)});
      }
      final kept = old.songIds.where(p.songIds.contains).toList();
      final newOrder = p.songIds.where(old.songIds.contains).toList();
      if (!listEquals(kept, newOrder)) {
        await _api.put('/api/library/playlists/${_sid(p.id)}/order', body: {'track_ids': p.songIds});
      }
      final i = before.playlists.indexWhere((x) => x.id == p.id);
      before.playlists[i] = StoredPlaylist(id: p.id, title: p.title, coverUrl: p.coverUrl, songIds: [...p.songIds]);
    }

    // Settings.
    if (!mapEquals(before.settings, now.settings)) {
      await _api.put('/api/library/settings', body: {
        'audio_quality': _qualityToApi[now.settings['audioQuality']] ?? 'high',
        'wifi_only_downloads': now.settings['wifiOnly'] ?? true,
        'explicit_content': now.settings['explicit'] ?? true,
        'push_notifications': now.settings['push'] ?? true,
        'volume': (now.settings['volume'] as num? ?? 0.8).toDouble(),
      });
    }
    // Recently played is recorded by the server when a song starts.
    _synced = now;
  }
}
