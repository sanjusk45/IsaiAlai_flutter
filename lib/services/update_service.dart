import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import '../config/app_config.dart';

/// A newer APK published on the backend (`GET /api/app/version`).
class AppUpdateInfo {
  final String latestVersion;
  final int latestBuild;
  final String currentVersion;
  final int currentBuild;
  final bool forceUpdate;
  final String apkUrl;
  final String releaseNotes;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.latestBuild,
    required this.currentVersion,
    required this.currentBuild,
    required this.forceUpdate,
    required this.apkUrl,
    required this.releaseNotes,
  });
}

/// Checks whether a newer IsaiAlai APK is available.
///
/// The app is installed from an APK (not the Play Store), so the backend says
/// which build is newest. The phone's build is the `+N` part of `version:` in
/// pubspec.yaml; when the backend's `build_number` is higher, the user is
/// offered the update.
class UpdateService {
  UpdateService._();

  /// Per-CPU APKs built with `flutter build apk --split-per-abi` get
  /// 1000 × this code added to their Android version code
  /// (e.g. 1.0.0+1 → 2001 for arm64). 0 = the universal APK.
  static const _abiByCode = {1: 'armv7', 2: 'arm64', 4: 'x86_64'};

  /// The `+N` build from pubspec.yaml and which APK type this install is.
  static ({int build, String abi}) _parseVersionCode(String raw) {
    final code = int.tryParse(raw) ?? 0;
    final abi = _abiByCode[code ~/ 1000] ?? 'universal';
    return (build: abi == 'universal' ? code : code % 1000, abi: abi);
  }

  /// The popup is shown at most once per app launch.
  static bool _checkedThisLaunch = false;

  /// Only Android installs come from an APK; web and iOS update elsewhere.
  static bool get isSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android && !AppConfig.useMock;

  /// This app's version, e.g. "1.0.1 (2)".
  static Future<String> currentVersionLabel() async {
    final info = await PackageInfo.fromPlatform();
    return '${info.version} (${_parseVersionCode(info.buildNumber).build})';
  }

  /// Returns the update to offer, or null when up to date, offline, or the
  /// check already ran this launch. Never throws.
  static Future<AppUpdateInfo?> checkOnLaunch() async {
    if (_checkedThisLaunch) return null;
    _checkedThisLaunch = true;
    return check();
  }

  /// Asks the backend now (used by "Check for updates" in Settings).
  static Future<AppUpdateInfo?> check() async {
    if (!isSupported) return null;
    try {
      final info = await PackageInfo.fromPlatform();
      final installed = _parseVersionCode(info.buildNumber);
      final currentBuild = installed.build;

      // A sleeping Render server can take a while to wake up.
      final res = await http
          .get(Uri.parse('${AppConfig.apiBaseUrl}/api/app/version'))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;

      final latestBuild = (j['build_number'] as num?)?.toInt() ?? 0;
      // Download the same APK type that is installed: Android refuses to
      // install e.g. the universal APK (code 2) over an arm64 one (code 2001).
      final urls = (j['apk_urls'] as Map?)?.cast<String, dynamic>() ?? const {};
      final apkUrl = ((urls[installed.abi] as String?) ?? (j['apk_url'] as String?) ?? '').trim();
      if (latestBuild <= currentBuild || apkUrl.isEmpty) return null;

      final minBuild = (j['min_build_number'] as num?)?.toInt() ?? 0;
      return AppUpdateInfo(
        latestVersion: (j['latest_version'] as String?) ?? '',
        latestBuild: latestBuild,
        currentVersion: info.version,
        currentBuild: currentBuild,
        // Forced when the backend says so, or this build is too old to keep.
        forceUpdate: j['force_update'] == true || currentBuild < minBuild,
        apkUrl: apkUrl,
        releaseNotes: (j['release_notes'] as String?) ?? '',
      );
    } catch (e) {
      debugPrint('Update check skipped: $e');
      return null;
    }
  }
}
