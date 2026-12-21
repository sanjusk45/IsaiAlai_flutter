import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/admin_download.dart';
import '../models/song.dart';
import '../models/spatial_settings.dart';
import 'api/api_client.dart';

/// A download that is still running.
class DownloadJob {
  final String key;
  final Song song;
  final DownloadMode mode;
  final SpatialSettings? effects;
  int received = 0;
  bool saving = false;
  StreamSubscription<List<int>>? _sub;
  bool _cancelled = false;

  DownloadJob(this.key, this.song, this.mode, this.effects);

  /// The server makes the MP3 while sending it, so its size isn't known in
  /// advance: 320 kbps is 40 000 bytes a second of song.
  double get progress {
    final seconds = song.duration.inSeconds;
    if (seconds <= 0) return 0;
    return (received / (seconds * 40000)).clamp(0.0, 0.99);
  }
}

/// The admin Download Gallery: makes MP3s (normal or 8D) on the server,
/// saves them in the phone's Download/IsaiAlai folder and remembers them.
/// Android only.
class AdminDownloadService extends ChangeNotifier {
  AdminDownloadService._();
  static final AdminDownloadService instance = AdminDownloadService._();

  static const _channel = MethodChannel('isaialai/downloads');
  static const _prefsKey = 'admin_download_gallery';

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Needs the real server (8D and conversion run there).
  static bool get serverAvailable => !AppConfig.useMock || AppConfig.hasApiOverride;

  final List<AdminDownload> _items = [];
  final Map<String, DownloadJob> _jobs = {};
  bool _loaded = false;

  List<AdminDownload> get items => List.unmodifiable(_items);
  List<DownloadJob> get jobs => _jobs.values.toList();

  static String jobKey(Song song, DownloadMode mode) => '${song.id}|${mode.name}';
  bool isRunning(Song song, DownloadMode mode) => _jobs.containsKey(jobKey(song, mode));

  /// Reads the saved list and drops files that were deleted outside the app.
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null) {
        _items
          ..clear()
          ..addAll((jsonDecode(raw) as List).map((e) => AdminDownload.fromJson(Map<String, dynamic>.from(e as Map))));
      }
    } catch (e) {
      debugPrint('Download gallery could not be read: $e');
    }
    notifyListeners();
    if (!supported) return;
    final gone = <AdminDownload>[];
    for (final d in _items) {
      if (await _channel.invokeMethod<bool>('exists', {'uri': d.uri}) != true) gone.add(d);
    }
    if (gone.isNotEmpty) {
      _items.removeWhere(gone.contains);
      await _save();
      notifyListeners();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(_items.map((d) => d.toJson()).toList()));
  }

  /// Downloads [song] as an MP3 ([effects] only for 8D). Returns the saved
  /// file, or null when it was cancelled. Throws with a readable message.
  Future<AdminDownload?> download(Song song, DownloadMode mode, {SpatialSettings? effects}) async {
    if (!supported) throw const FormatException('Downloads work in the Android app.');
    if (!song.audioUrl.startsWith('http')) throw const FormatException('This song has no online audio to download.');
    final key = jobKey(song, mode);
    if (_jobs.containsKey(key)) throw const FormatException('This song is already downloading.');
    final fx = mode == DownloadMode.spatial8d ? (effects ?? const SpatialSettings()) : null;
    final job = DownloadJob(key, song, mode, fx);
    _jobs[key] = job;
    notifyListeners();

    File? temp;
    try {
      if (await _channel.invokeMethod<bool>('ensurePermission') != true) {
        throw const FormatException('Storage permission is needed to save to Download/IsaiAlai.');
      }
      final res = await ApiClient.instance.getStream('/api/audio/download', query: {
        'url': song.audioUrl,
        'mode': mode.apiValue,
        'title': song.title,
        'artist': song.artist,
        'album': song.album,
        if (fx != null) ...{
          'speed': fx.speed,
          'punch': fx.punch,
          'vocal_center': '${fx.vocalCenter}',
          'beat_sync': '${fx.beatSync}',
          'surround': '${fx.surround}',
        },
      });
      final dir = await _channel.invokeMethod<String>('tempDir');
      temp = File('$dir/dl_${DateTime.now().microsecondsSinceEpoch}.mp3');
      final sink = temp.openWrite();
      final done = Completer<void>();
      job._sub = res.stream.listen(
        (chunk) {
          sink.add(chunk);
          job.received += chunk.length;
          notifyListeners();
        },
        onError: (Object e) {
          if (!done.isCompleted) done.completeError(e);
        },
        onDone: () {
          if (!done.isCompleted) done.complete();
        },
        cancelOnError: true,
      );
      try {
        await done.future;
      } finally {
        await sink.close();
      }
      if (job._cancelled) return null;
      if (job.received < 16 * 1024) {
        throw const FormatException('The server sent no audio for this song. Try again later.');
      }

      job.saving = true;
      notifyListeners();
      final name = _fileName(song, mode);
      final saved = await _channel.invokeMapMethod<String, dynamic>('save', {'path': temp.path, 'name': name});
      temp = null; // moved by Android
      if (saved == null) throw const FormatException('The file could not be saved.');
      final item = AdminDownload(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        songId: song.id,
        title: song.title,
        artist: song.artist,
        album: song.album,
        coverUrl: song.coverUrl,
        mode: mode,
        effects: fx,
        uri: saved['uri'] as String,
        fileName: saved['name'] as String? ?? name,
        bytes: job.received,
        savedAt: DateTime.now(),
      );
      _items.insert(0, item);
      await _save();
      return item;
    } on ApiException catch (e) {
      if (job._cancelled) return null;
      throw FormatException(e.message);
    } on PlatformException catch (e) {
      throw FormatException(e.message ?? 'The file could not be saved.');
    } on FormatException {
      rethrow;
    } catch (e) {
      if (job._cancelled) return null;
      throw const FormatException('The download stopped. Check your connection and try again.');
    } finally {
      _jobs.remove(key);
      if (temp != null && await temp.exists()) await temp.delete();
      notifyListeners();
    }
  }

  /// Stops a running download; the server stops making the file too.
  Future<void> cancel(DownloadJob job) async {
    job._cancelled = true;
    await job._sub?.cancel();
    _jobs.remove(job.key);
    notifyListeners();
  }

  /// Plays the file in the phone's music player. False if none can.
  Future<bool> open(AdminDownload d) async => await _channel.invokeMethod<bool>('open', {'uri': d.uri}) == true;

  /// Deletes the file and its entry. False if Android refused to delete the
  /// file (it is then only removed from the list).
  Future<bool> delete(AdminDownload d) async {
    var deleted = false;
    try {
      deleted = await _channel.invokeMethod<bool>('delete', {'uri': d.uri}) == true;
    } on PlatformException catch (e) {
      debugPrint('Delete failed: ${e.message}');
    }
    _items.removeWhere((x) => x.id == d.id);
    await _save();
    notifyListeners();
    return deleted;
  }

  /// "Title (8D).mp3"; characters a phone can't store in a name become spaces.
  static String _fileName(Song song, DownloadMode mode) {
    var name = song.title.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]+'), ' ').trim();
    name = name.replaceAll(RegExp(r'^\.+|\.+$'), '').trim();
    if (name.isEmpty) name = 'song';
    if (name.length > 100) name = name.substring(0, 100).trim();
    return mode == DownloadMode.spatial8d ? '$name (8D).mp3' : '$name.mp3';
  }
}
