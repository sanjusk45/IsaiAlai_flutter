import 'package:flutter/foundation.dart';

/// Build-time settings:
///   flutter run --dart-define=API_BASE_URL=https://api.example.com
///   flutter run --dart-define=USE_MOCK=true      (offline demo data, no server)
class AppConfig {
  AppConfig._();

  static const bool useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);

  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// The SoundWave API. Defaults to a server on this computer; the Android
  /// emulator reaches the host computer at 10.0.2.2.
  static String get apiBaseUrl {
    if (_apiBaseUrl.isNotEmpty) return _apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000';
    return 'http://localhost:8000';
  }
}
