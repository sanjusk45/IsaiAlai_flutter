import 'package:flutter/material.dart';

import '../models/admin_download.dart';
import '../services/admin_download_service.dart';
import '../theme/app_colors.dart';
import '../user/widgets/cover_image.dart';
import 'admin_widgets.dart';
import 'download_new_sheet.dart';

/// Super Admin only: songs saved as real MP3 files, Normal or 8D, in the
/// phone's Download/IsaiAlai folder. Android only.
class DownloadGalleryScreen extends StatefulWidget {
  const DownloadGalleryScreen({super.key});

  @override
  State<DownloadGalleryScreen> createState() => _DownloadGalleryScreenState();
}

enum _Filter { all, normal, spatial8d }

class _DownloadGalleryScreenState extends State<DownloadGalleryScreen> {
  final _service = AdminDownloadService.instance;
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    _service.load();
  }

  Future<void> _delete(AdminDownload d) async {
    if (!await confirmDelete(context, '"${d.fileName}" from the phone')) return;
    final deleted = await _service.delete(d);
    if (!mounted) return;
    adminSnack(context, deleted ? 'Deleted ${d.fileName}' : 'Removed from the list. Delete the file from Download/IsaiAlai yourself.');
  }

  Future<void> _open(AdminDownload d) async {
    if (!await _service.open(d) && mounted) adminSnack(context, 'No music player found to open this file.');
  }

  @override
  Widget build(BuildContext context) {
    if (!AdminDownloadService.supported) {
      return const AdminPage(title: 'Download Gallery', children: [
        _Notice(icon: Icons.phone_android, text: 'Downloads work in the IsaiAlai Android app. Open the admin panel on your phone.'),
      ]);
    }
    return ListenableBuilder(
      listenable: _service,
      builder: (context, _) {
        final all = _service.items;
        final shown = all.where((d) {
          return switch (_filter) {
            _Filter.all => true,
            _Filter.normal => d.mode == DownloadMode.normal,
            _Filter.spatial8d => d.mode == DownloadMode.spatial8d,
          };
        }).toList();
        final count8d = all.where((d) => d.mode == DownloadMode.spatial8d).length;

        return AdminPage(
          title: 'Download Gallery (${all.length})',
          actions: [
            AdminActionButton(
              label: 'New download',
              icon: Icons.download_rounded,
              onPressed: AdminDownloadService.serverAvailable ? () => showNewDownloadSheet(context) : () => adminSnack(context, 'Downloads need the IsaiAlai server (not the demo data).'),
            ),
          ],
          children: [
            const _Notice(icon: Icons.folder_outlined, text: 'Files are saved in the phone\'s Download/IsaiAlai folder as MP3 (320 kbps).'),
            const SizedBox(height: 12),
            for (final job in _service.jobs) _JobCard(job: job, onCancel: () => _service.cancel(job)),
            SegmentedButton<_Filter>(
              segments: [
                ButtonSegment(value: _Filter.all, label: Text('All ${all.length}')),
                ButtonSegment(value: _Filter.normal, icon: const Icon(Icons.music_note_outlined), label: Text('Normal ${all.length - count8d}')),
                ButtonSegment(value: _Filter.spatial8d, icon: const Icon(Icons.surround_sound_outlined), label: Text('8D $count8d')),
              ],
              selected: {_filter},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _filter = v.first),
            ),
            const SizedBox(height: 12),
            if (shown.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Text('No downloads yet.\nTap "New download" to save a song.',
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
                ),
              )
            else
              ...shown.map((d) => _DownloadCard(item: d, onOpen: () => _open(d), onDelete: () => _delete(d))),
          ],
        );
      },
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Notice({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, color: AppColors.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.text70, fontSize: 13))),
        ]),
      );
}

class _ModeBadge extends StatelessWidget {
  final DownloadMode mode;
  const _ModeBadge(this.mode);

  @override
  Widget build(BuildContext context) {
    final is8d = mode == DownloadMode.spatial8d;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: is8d ? AppColors.accentGradient : null,
        color: is8d ? null : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(mode.label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: is8d ? AppColors.onAccent : AppColors.text70)),
    );
  }
}

class _JobCard extends StatelessWidget {
  final DownloadJob job;
  final VoidCallback onCancel;
  const _JobCard({required this.job, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final mb = (job.received / (1024 * 1024)).toStringAsFixed(1);
    return Card(
      color: adminCardColor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              CoverImage(job.song.coverUrl, width: 40, height: 40, borderRadius: BorderRadius.circular(6)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(job.song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(job.saving ? 'Saving to Download/IsaiAlai…' : (job.mode == DownloadMode.spatial8d ? 'Making 8D… $mb MB' : 'Downloading… $mb MB'),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ]),
              ),
              _ModeBadge(job.mode),
              IconButton(tooltip: 'Cancel', onPressed: job.saving ? null : onCancel, icon: const Icon(Icons.close)),
            ]),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: LinearProgressIndicator(value: job.saving || job.received == 0 ? null : job.progress, minHeight: 5, borderRadius: BorderRadius.circular(3)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DownloadCard extends StatelessWidget {
  final AdminDownload item;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  const _DownloadCard({required this.item, required this.onOpen, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final detail = item.effects != null ? describeEffects(item.effects!) : 'Original sound';
    return Card(
      color: adminCardColor,
      child: ListTile(
        onTap: onOpen,
        leading: CoverImage(item.coverUrl, width: 48, height: 48, borderRadius: BorderRadius.circular(6)),
        title: Row(children: [
          Flexible(child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold))),
          const SizedBox(width: 6),
          _ModeBadge(item.mode),
        ]),
        subtitle: Text('${item.artist}\n$detail · ${item.sizeLabel} · ${timeAgo(item.savedAt)}', maxLines: 2, overflow: TextOverflow.ellipsis),
        isThreeLine: true,
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(tooltip: 'Play', icon: const Icon(Icons.play_circle_outline), onPressed: onOpen),
          IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline, color: Color(0xFFE53935)), onPressed: onDelete),
        ]),
      ),
    );
  }
}
