/// Build-time settings:
///   flutter run                                   (uses the live Render backend)
///   flutter run --dart-define=API_BASE_URL=http://localhost:8000   (local backend)
///   flutter run --dart-define=USE_MOCK=true       (offline demo data, no server)
class AppConfig {
  AppConfig._();

  static const bool useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);

  /// The live IsaiAlai backend (lsaiAlai_service on Render).
  static const String _backendBaseUrl = 'https://lsaialai-service.onrender.com';

  /// Optional override, e.g. a backend running on this computer. (The Android
  /// emulator reaches this computer at http://10.0.2.2:8000.)
  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// A server was chosen at build time, so server features (8D) can be tried
  /// together with demo data.
  static bool get hasApiOverride => _apiBaseUrl.isNotEmpty;

  /// The IsaiAlai API the app talks to.
  static String get apiBaseUrl {
    final url = _apiBaseUrl.isNotEmpty ? _apiBaseUrl : _backendBaseUrl;
    return url.replaceAll(RegExp(r'/+$'), '');
  }
}
