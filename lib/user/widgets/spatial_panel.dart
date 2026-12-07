import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/spatial_settings.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';

/// "8D Studio": moods, speed, beat punch, vocal center, beat sync, 360°.
Future<void> showSpatialPanel(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => const SpatialPanel(),
    );

class SpatialPanel extends StatelessWidget {
  const SpatialPanel({super.key});

  static String _title(String s) => s[0].toUpperCase() + s.substring(1);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fx = state.spatialSettings;
    final on = state.spatial8d;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.text24, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.headphones_rounded, color: AppColors.hot),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('8D Studio', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
                      Text('Use headphones', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Switch(value: on, activeTrackColor: AppColors.hot, onChanged: (_) => state.toggle8d()),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              spacing: 10,
              children: [
                for (final m in SpatialMood.values)
                  Expanded(
                    child: _MoodCard(mood: m, selected: on && fx == m.settings, onTap: () => state.applySpatialMood(m)),
                  ),
              ],
            ),
            const _Label('Speed (each side)'),
            _Choices(
              values: SpatialSettings.speeds.keys.toList(),
              selected: fx.speed,
              label: (v) => '${_title(v)} ${SpatialSettings.speeds[v]}s',
              onTap: state.setOrbitSpeed,
            ),
            const _Label('Beat punch (both ears)'),
            _Choices(
              values: SpatialSettings.punchLevels,
              selected: fx.punch,
              label: _title,
              onTap: (v) => state.updateSpatial(fx.copyWith(punch: v)),
            ),
            const SizedBox(height: 10),
            _Toggle(
              icon: Icons.mic_rounded,
              title: 'Vocal Center',
              subtitle: 'Voice stays in the middle, music moves',
              value: fx.vocalCenter,
              onChanged: (v) => state.updateSpatial(fx.copyWith(vocalCenter: v)),
            ),
            _Toggle(
              icon: Icons.graphic_eq_rounded,
              title: 'Beat Sync',
              subtitle: state.beatSyncStatus ?? 'Changes side on the beat',
              value: fx.beatSync,
              onChanged: (v) => state.updateSpatial(fx.copyWith(beatSync: v)),
            ),
            _Toggle(
              icon: Icons.threesixty_rounded,
              title: '360° Surround',
              subtitle: 'Also moves in front and behind you',
              value: fx.surround,
              onChanged: (v) => state.updateSpatial(fx.copyWith(surround: v)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text70)),
      );
}

class _MoodCard extends StatelessWidget {
  final SpatialMood mood;
  final bool selected;
  final VoidCallback onTap;
  const _MoodCard({required this.mood, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.hot : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: Column(
              children: [
                Text(mood.emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(height: 4),
                Text(mood.label,
                    style: TextStyle(fontWeight: FontWeight.w800, color: selected ? AppColors.onAccent : AppColors.text)),
                Text(mood.hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: selected ? AppColors.onAccent : AppColors.textMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Choices extends StatelessWidget {
  final List<String> values;
  final String selected;
  final String Function(String) label;
  final ValueChanged<String> onTap;
  const _Choices({required this.values, required this.selected, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        for (final v in values)
          Expanded(
            child: Semantics(
              button: true,
              selected: v == selected,
              child: Material(
                color: v == selected ? AppColors.accent : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onTap(v),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label(v),
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: v == selected ? AppColors.onAccent : AppColors.text)),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _Toggle(
      {required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: Icon(icon, color: value ? AppColors.accent : AppColors.text54),
        title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        activeTrackColor: AppColors.accent,
        value: value,
        onChanged: onChanged,
      );
}
