import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ota_update/ota_update.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/update_service.dart';
import '../theme/app_colors.dart';

/// Shows "New Update Available!" for [info]. "Update Now" downloads the APK
/// inside the app and opens Android's installer; the old app is replaced and
/// logins, playlists and settings are kept (same package, same signing key).
/// A forced update cannot be dismissed.
Future<void> showUpdateDialog(BuildContext context, AppUpdateInfo info) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !info.forceUpdate,
    builder: (_) => PopScope(canPop: !info.forceUpdate, child: _UpdateDialog(info: info)),
  );
}

enum _Phase { ask, downloading, installing, failed }

class _UpdateDialog extends StatefulWidget {
  final AppUpdateInfo info;
  const _UpdateDialog({required this.info});

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  _Phase _phase = _Phase.ask;
  double? _progress; // 0–1, null while the size is unknown
  String _error = '';
  StreamSubscription<OtaEvent>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _startUpdate() {
    setState(() {
      _phase = _Phase.downloading;
      _progress = null;
    });
    try {
      _sub = OtaUpdate()
          .execute(widget.info.apkUrl, destinationFilename: 'IsaiAlai-${widget.info.latestVersion}.apk')
          .listen(_onEvent, onError: (Object e) => _fail('$e'));
    } catch (e) {
      _fail('$e');
    }
  }

  void _onEvent(OtaEvent e) {
    if (!mounted) return;
    switch (e.status) {
      case OtaStatus.DOWNLOADING:
        final pct = double.tryParse(e.value ?? '');
        setState(() => _progress = pct == null ? null : (pct / 100).clamp(0.0, 1.0));
      case OtaStatus.INSTALLING:
      case OtaStatus.INSTALLATION_DONE:
        setState(() => _phase = _Phase.installing);
      case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
        _fail('Allow "Install unknown apps" for IsaiAlai in your phone settings, then try again.');
      case OtaStatus.CANCELED:
        setState(() => _phase = _Phase.ask);
      default:
        _fail(e.value ?? 'The download did not finish.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.failed;
      _error = message;
    });
  }

  /// Fallback: download the APK in the browser and install it from there.
  Future<void> _openInBrowser() async {
    final ok = await launchUrl(Uri.parse(widget.info.apkUrl), mode: LaunchMode.externalApplication);
    if (!ok && mounted) _fail('Could not open the download link.');
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final busy = _phase == _Phase.downloading || _phase == _Phase.installing;

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.accentGradient),
            child: const Icon(Icons.system_update_alt_rounded, color: AppColors.onAccent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'New Update Available! (v${info.latestVersion})',
              style: const TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('You have v${info.currentVersion}.', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
          if (info.releaseNotes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(info.releaseNotes, style: const TextStyle(color: AppColors.text, height: 1.4)),
          ],
          if (info.forceUpdate) ...[
            const SizedBox(height: 12),
            const Text('This update is required to keep using IsaiAlai.',
                style: TextStyle(color: AppColors.hot, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
          if (_phase == _Phase.downloading) ...[
            const SizedBox(height: 18),
            LinearProgressIndicator(
              value: _progress,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              backgroundColor: AppColors.surfaceHigh,
              valueColor: const AlwaysStoppedAnimation(AppColors.accent),
            ),
            const SizedBox(height: 8),
            Text(
              _progress == null ? 'Downloading…' : 'Downloading… ${(_progress! * 100).round()}%',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
          if (_phase == _Phase.installing) ...[
            const SizedBox(height: 16),
            const Text('Tap "Update" on the installer screen to finish.',
                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w600)),
          ],
          if (_phase == _Phase.failed) ...[
            const SizedBox(height: 16),
            Text(_error, style: const TextStyle(color: AppColors.hot, fontSize: 13)),
          ],
        ],
      ),
      actions: [
        if (!info.forceUpdate && !busy)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later', style: TextStyle(color: AppColors.textMuted)),
          ),
        if (_phase == _Phase.failed)
          TextButton(
            onPressed: _openInBrowser,
            child: const Text('Download in browser', style: TextStyle(color: AppColors.accent)),
          ),
        if (_phase == _Phase.ask || _phase == _Phase.failed)
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.onAccent),
            onPressed: _startUpdate,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(_phase == _Phase.failed ? 'Try Again' : 'Update Now'),
          ),
      ],
    );
  }
}
