import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/admin_download.dart';
import '../models/song.dart';
import '../models/spatial_settings.dart';
import '../services/admin_download_service.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../user/widgets/cover_image.dart';
import 'admin_widgets.dart';

/// Bottom sheet of the admin Download Gallery: pick a song, Normal or 8D,
/// the 8D options, then Download.
Future<void> showNewDownloadSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _NewDownloadSheet(),
    );

class _NewDownloadSheet extends StatefulWidget {
  const _NewDownloadSheet();

  @override
  State<_NewDownloadSheet> createState() => _NewDownloadSheetState();
}

class _NewDownloadSheetState extends State<_NewDownloadSheet> {
  String _query = '';
  List<Song> _online = [];
  bool _searching = false;
  Timer? _debounce;
  Song? _song;
  DownloadMode _mode = DownloadMode.spatial8d;
  late SpatialSettings _fx = context.read<AppState>().spatialSettings;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onQuery(String v) {
    setState(() => _query = v.trim());
    _debounce?.cancel();
    if (_query.length < 2) {
      setState(() => _online = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final q = _query;
      setState(() => _searching = true);
      try {
        final r = await context.read<AppState>().searchRemote(q);
        if (mounted && q == _query) setState(() => _online = r.songs);
      } catch (_) {
        // The catalogue results below still work.
      } finally {
        if (mounted) setState(() => _searching = false);
      }
    });
  }

  List<Song> _results(AppState state) {
    final q = _query.toLowerCase();
    final seen = <String>{};
    final out = <Song>[];
    for (final s in [
      ...state.allSongs.where((s) => q.isEmpty || '${s.title} ${s.artist} ${s.album}'.toLowerCase().contains(q)),
      ..._online,
    ]) {
      if (s.audioUrl.startsWith('http') && seen.add(s.id)) out.add(s);
      if (out.length >= 40) break;
    }
    return out;
  }

  void _start() {
    final song = _song;
    if (song == null) return;
    final service = AdminDownloadService.instance;
    final messenger = ScaffoldMessenger.of(context);
    service.download(song, _mode, effects: _mode == DownloadMode.spatial8d ? _fx : null).then((saved) {
      if (saved != null) {
        messenger.showSnackBar(SnackBar(backgroundColor: adminGreen, content: Text('Saved to Download/IsaiAlai/${saved.fileName}')));
      }
    }, onError: (Object e) {
      messenger.showSnackBar(SnackBar(backgroundColor: AppColors.hot, content: Text('${song.title}: ${e is FormatException ? e.message : e}')));
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final results = _results(state);
    final busy = _song != null && AdminDownloadService.instance.isRunning(_song!, _mode);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.text24, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 14),
            const Text('New download', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Saved as MP3 (320 kbps) in the phone\'s Download/IsaiAlai folder.', style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 16),
            _label('1. Song'),
            if (_song != null)
              _SongTile(song: _song!, selected: true, onTap: () => setState(() => _song = null), trailing: const Icon(Icons.close))
            else ...[
              AdminSearchField(hint: 'Search song, artist or movie', onChanged: _onQuery),
              if (_searching) const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: 8),
              if (results.isEmpty)
                const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('No songs found.', style: TextStyle(color: AppColors.textMuted))))
              else
                ...results.map((s) => _SongTile(song: s, onTap: () => setState(() => _song = s))),
            ],
            if (_song != null) ...[
              const SizedBox(height: 18),
              _label('2. Kind'),
              SegmentedButton<DownloadMode>(
                segments: const [
                  ButtonSegment(value: DownloadMode.normal, icon: Icon(Icons.music_note_outlined), label: Text('Normal')),
                  ButtonSegment(value: DownloadMode.spatial8d, icon: Icon(Icons.surround_sound_outlined), label: Text('8D')),
                ],
                selected: {_mode},
                onSelectionChanged: (v) => setState(() => _mode = v.first),
              ),
              const SizedBox(height: 6),
              Text(
                _mode == DownloadMode.normal
                    ? 'The song as it is, converted to MP3.'
                    : 'The sound moves around your head. Best with headphones.',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              if (_mode == DownloadMode.spatial8d) ...[
                const SizedBox(height: 18),
                _label('3. 8D options'),
                _EffectsEditor(value: _fx, onChanged: (v) => setState(() => _fx = v)),
              ],
              const SizedBox(height: 22),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: adminGreen),
                onPressed: busy ? null : _start,
                icon: const Icon(Icons.download_rounded),
                label: Text(busy ? 'Already downloading' : 'Download ${_mode.label} MP3'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text70)),
      );
}

class _SongTile extends StatelessWidget {
  final Song song;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;
  const _SongTile({required this.song, required this.onTap, this.selected = false, this.trailing});

  @override
  Widget build(BuildContext context) => Card(
        color: selected ? AppColors.surfaceHigh : adminCardColor,
        child: ListTile(
          onTap: onTap,
          leading: CoverImage(song.coverUrl, width: 44, height: 44, borderRadius: BorderRadius.circular(6)),
          title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${song.artist} • ${song.album}', maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: trailing,
        ),
      );
}

/// The same choices as the player's 8D Studio, for the file being made.
class _EffectsEditor extends StatelessWidget {
  final SpatialSettings value;
  final ValueChanged<SpatialSettings> onChanged;
  const _EffectsEditor({required this.value, required this.onChanged});

  static String _cap(String s) => '${s[0].toUpperCase()}${s.substring(1)}';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in SpatialMood.values)
              ChoiceChip(
                label: Text('${m.emoji} ${m.label}'),
                selected: value == m.settings,
                onSelected: (_) => onChanged(m.settings),
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text('Orbit speed', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final e in SpatialSettings.speeds.entries)
              ChoiceChip(
                label: Text('${_cap(e.key)} · ${e.value}s'),
                selected: value.speed == e.key,
                onSelected: (_) => onChanged(value.copyWith(speed: e.key)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const Text('Beat punch (both ears)', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final p in SpatialSettings.punchLevels)
              ChoiceChip(label: Text(_cap(p)), selected: value.punch == p, onSelected: (_) => onChanged(value.copyWith(punch: p))),
          ],
        ),
        const SizedBox(height: 6),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Voice in the centre'),
          subtitle: const Text('Only the music moves'),
          value: value.vocalCenter,
          onChanged: (v) => onChanged(value.copyWith(vocalCenter: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Beat sync'),
          subtitle: const Text('Changes sides on the beat'),
          value: value.beatSync,
          onChanged: (v) => onChanged(value.copyWith(beatSync: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('360 surround'),
          subtitle: const Text('Also moves in front and behind'),
          value: value.surround,
          onChanged: (v) => onChanged(value.copyWith(surround: v)),
        ),
      ],
    );
  }
}
