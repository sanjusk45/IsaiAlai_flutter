import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/report.dart';
import '../state/app_state.dart';
import '../user/widgets/cover_image.dart';
import 'admin_widgets.dart';
import '../theme/app_colors.dart';

class DashboardOverviewScreen extends StatelessWidget {
  const DashboardOverviewScreen({super.key});

  String _num(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final stats = state.dashboardStats;
    final topSongs = state.trendingSongs.take(5).toList();
    final alerts = state.scanLogs.where((s) => s.result != ScanResult.passed).take(3).toList();

    if (stats == null) {
      return const Center(child: CircularProgressIndicator(color: adminGreen));
    }

    final storagePct = (stats.storageUsedMb / stats.storageQuotaMb).clamp(0.0, 1.0);

    return AdminPage(
      title: 'Dashboard Overview',
      onRefresh: state.loadAdminData,
      actions: [IconButton(tooltip: 'Refresh', icon: const Icon(Icons.refresh), onPressed: state.loadAdminData)],
      children: [
        LayoutBuilder(builder: (ctx, c) {
          final cols = c.maxWidth >= 900 ? 4 : 2;
          final w = (c.maxWidth - (cols - 1) * 12) / cols;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _StatCard(width: w, icon: Icons.people, color: Color(0xFF0288D1), label: 'Registered Users', value: _num(stats.totalUsers)),
              _StatCard(width: w, icon: Icons.library_music, color: adminGreen, label: 'Total Songs', value: _num(stats.totalSongs)),
              _StatCard(width: w, icon: Icons.play_circle, color: Color(0xFFEF6C00), label: 'Streams Today', value: _num(stats.streamsToday)),
              _StatCard(width: w, icon: Icons.calendar_month, color: Color(0xFFAB47BC), label: 'Streams This Month', value: _num(stats.streamsThisMonth)),
            ],
          );
        }),
        const SizedBox(height: 12),
        Card(
          color: adminCardColor,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [Icon(Icons.storage, color: Color(0xFF00897B)), SizedBox(width: 8), Text('Server Storage', style: TextStyle(fontWeight: FontWeight.bold))]),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: storagePct,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(5),
                  backgroundColor: AppColors.text10,
                  valueColor: AlwaysStoppedAnimation(storagePct > 0.85 ? Color(0xFFE53935) : Color(0xFF00897B)),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(stats.storageUsedMb / 1024).toStringAsFixed(2)} GB of ${(stats.storageQuotaMb / 1024).toStringAsFixed(0)} GB used '
                  '(${(storagePct * 100).toStringAsFixed(1)}%)',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: adminCardColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text('Top Tracks (all-time streams)', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              ...topSongs.map((s) => ListTile(
                    leading: CoverImage(s.coverUrl, width: 40, height: 40, borderRadius: BorderRadius.circular(4)),
                    title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(s.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Text(_num(s.playCount), style: const TextStyle(color: AppColors.textMuted)),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: adminCardColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text('Needs Attention (${state.openReportCount} open reports)', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              if (alerts.isEmpty)
                const ListTile(title: Text('No scan alerts', style: TextStyle(color: AppColors.textMuted))),
              ...alerts.map((a) => ListTile(
                    leading: Icon(a.result == ScanResult.failed ? Icons.gpp_bad : Icons.warning_amber,
                        color: a.result == ScanResult.failed ? Color(0xFFE53935) : Color(0xFFEF6C00)),
                    title: Text(a.songTitle),
                    subtitle: Text('${a.scanType}: ${a.detail}'),
                  )),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final double width;
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  const _StatCard({required this.width, required this.icon, required this.color, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        margin: EdgeInsets.zero,
        color: adminCardColor,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 12),
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
