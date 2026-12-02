import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'edit_profile_screen.dart';
import 'widgets/now_playing_modal.dart' show formatDuration;
import '../theme/app_colors.dart';
import '../services/update_service.dart';
import '../widgets/update_dialog.dart';
import '../widgets/powered_by.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickSleepTimer(BuildContext context, AppState state) async {
    const options = [5, 15, 30, 45, 60];
    await showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Sleep Timer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ...options.map((m) => ListTile(
                  title: Text('$m minutes'),
                  onTap: () {
                    state.setSleepTimer(Duration(minutes: m));
                    Navigator.pop(ctx);
                  },
                )),
            ListTile(
              title: const Text('End of track'),
              onTap: () {
                state.setSleepAtEndOfTrack();
                Navigator.pop(ctx);
              },
            ),
            if (state.sleepTimerActive)
              ListTile(
                title: const Text('Turn off timer', style: TextStyle(color: Color(0xFFE53935))),
                onTap: () {
                  state.cancelSleepTimer();
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final remaining = state.sleepRemaining;
    final sleepLabel = state.sleepAtTrackEnd
        ? 'Stops at end of track'
        : remaining != null
            ? 'Stops in ${formatDuration(remaining)}'
            : 'Off';

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Edit Username & Avatar'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          ),
          const Divider(color: AppColors.text12),
          ListTile(
            leading: const Icon(Icons.graphic_eq),
            title: const Text('Audio Quality'),
            subtitle: Text(state.audioQuality),
            trailing: DropdownButton<String>(
              value: state.audioQuality,
              underline: const SizedBox.shrink(),
              items: AppState.audioQualityOptions
                  .map((e) => DropdownMenuItem(value: e, child: Text(e.split(' ').first)))
                  .toList(),
              onChanged: (val) {
                if (val != null) state.setAudioQuality(val);
              },
            ),
          ),
          ListTile(
            leading: Icon(Icons.bedtime_outlined, color: state.sleepTimerActive ? AppColors.accent : null),
            title: const Text('Sleep Timer'),
            subtitle: Text(sleepLabel),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pickSleepTimer(context, state),
          ),
          ListTile(
            leading: const Icon(Icons.volume_up_outlined),
            title: const Text('Volume'),
            subtitle: Slider(value: state.volume, onChanged: state.setVolume, activeColor: AppColors.accent),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.wifi),
            title: const Text('Download over Wi-Fi only'),
            value: state.wifiOnlyDownloads,
            onChanged: (_) => state.toggleWifiOnlyDownloads(),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.explicit_outlined),
            title: const Text('Allow Explicit Content'),
            value: state.explicitContent,
            onChanged: (_) => state.toggleExplicitContent(),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_none),
            title: const Text('Push Notifications'),
            value: state.pushNotifications,
            onChanged: (_) => state.togglePushNotifications(),
          ),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: const Text('Clear Cache'),
            subtitle: const Text('Frees cached artwork and audio. Downloads stay marked.'),
            onTap: () async {
              await state.clearCache();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(backgroundColor: AppColors.accent, content: Text('Cache cleared')),
                );
              }
            },
          ),
          if (UpdateService.isSupported) const _CheckForUpdatesTile(),
          const Divider(color: AppColors.text12),
          ListTile(
            leading: Icon(Icons.logout, color: Color(0xFFE53935)),
            title: const Text('Log Out', style: TextStyle(color: Color(0xFFE53935))),
            onTap: () async {
              await state.logout();
              if (context.mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
            },
          ),
          const SizedBox(height: 16),
          const PoweredBy(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Shows the installed version and checks the server for a newer APK.
class _CheckForUpdatesTile extends StatefulWidget {
  const _CheckForUpdatesTile();

  @override
  State<_CheckForUpdatesTile> createState() => _CheckForUpdatesTileState();
}

class _CheckForUpdatesTileState extends State<_CheckForUpdatesTile> {
  String _version = '';
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    UpdateService.currentVersionLabel().then((v) {
      if (mounted) setState(() => _version = v);
    });
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    final update = await UpdateService.check();
    if (!mounted) return;
    setState(() => _checking = false);
    if (update != null) {
      await showUpdateDialog(context, update);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: AppColors.accent, content: Text('You have the latest version')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.system_update_alt_rounded),
      title: const Text('Check for Updates'),
      subtitle: Text(_version.isEmpty ? 'IsaiAlai' : 'IsaiAlai v$_version'),
      trailing: _checking
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent))
          : null,
      onTap: _checking ? null : _check,
    );
  }
}
