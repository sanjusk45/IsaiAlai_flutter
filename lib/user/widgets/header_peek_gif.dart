import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/app_config.dart';
import '../../services/api/api_client.dart';

/// Small animated GIF (a door opens, he peeks, the door slams shut) shown in
/// the Home header only every [interval] — 10 minutes by default.
///
/// The server decides: `GET /api/app/header-peek` gives `enabled` and
/// `interval_seconds` (HEADER_PEEK_ENABLED / HEADER_PEEK_INTERVAL_MINUTES in
/// the backend .env). The last play time is saved on the device, so opening
/// the app or switching tabs never plays it early; between plays the spot
/// stays empty and takes no room.
class HeaderPeekGif extends StatefulWidget {
  static const asset = 'assets/gifs/header_peek.gif';

  /// Used when the server can't be reached.
  static const defaultInterval = Duration(minutes: 10);

  /// Length of the GIF (it plays once, ending on an empty frame).
  static const length = Duration(milliseconds: 4000);

  const HeaderPeekGif({super.key});

  @override
  State<HeaderPeekGif> createState() => _HeaderPeekGifState();
}

class _HeaderPeekGifState extends State<HeaderPeekGif> {
  static const _image = AssetImage(HeaderPeekGif.asset);
  static const _lastKey = 'header_peek_last_shown';

  Duration _interval = HeaderPeekGif.defaultInterval;
  bool _enabled = true;
  Timer? _next;
  Timer? _hide;
  bool _showing = false;
  int _run = 0; // new key each play so the GIF starts from frame 1

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _next?.cancel();
    _hide?.cancel();
    super.dispose();
  }

  /// Reads the server setting, then waits until [_interval] after the last play.
  Future<void> _start() async {
    if (!AppConfig.useMock) {
      try {
        final j = await ApiClient.instance.get('/api/app/header-peek') as Map;
        _enabled = j['enabled'] != false;
        final secs = (j['interval_seconds'] as num?)?.toInt() ?? 0;
        if (secs > 0) _interval = Duration(seconds: secs);
      } catch (_) {
        // Server unreachable: keep the defaults.
      }
    }
    if (!mounted || !_enabled) return;
    _scheduleNext();
  }

  Future<void> _scheduleNext() async {
    final now = DateTime.now();
    DateTime last;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_lastKey);
      if (saved == null) {
        // First time ever: start the clock now (no play on open).
        last = now;
        await prefs.setInt(_lastKey, now.millisecondsSinceEpoch);
      } else {
        last = DateTime.fromMillisecondsSinceEpoch(saved);
      }
    } catch (_) {
      last = now; // storage unavailable: count from now
    }
    var wait = last.add(_interval).difference(now);
    if (wait.isNegative) wait = Duration.zero;
    _next?.cancel();
    _next = Timer(wait, _play);
  }

  Future<void> _play() async {
    if (!mounted) return;
    // Drop the cached animation so it restarts instead of resuming.
    PaintingBinding.instance.imageCache.evict(_image);
    setState(() {
      _showing = true;
      _run++;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
    _hide?.cancel();
    _hide = Timer(HeaderPeekGif.length, () {
      if (mounted) setState(() => _showing = false);
    });
    _next?.cancel();
    _next = Timer(_interval, _play);
  }

  @override
  Widget build(BuildContext context) {
    // Takes room only while playing, so the greeting isn't cut short otherwise.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      width: _showing ? 76 : 0,
      height: 57,
      child: _showing
          ? Image(
              key: ValueKey(_run),
              image: _image,
              fit: BoxFit.contain,
              gaplessPlayback: false,
              filterQuality: FilterQuality.medium,
            )
          : null,
    );
  }
}
