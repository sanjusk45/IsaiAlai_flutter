import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/report.dart';
import '../state/app_state.dart';
import 'admin_widgets.dart';
import 'upload_song_screen.dart';
import '../theme/app_colors.dart';

class ReportsScanLogsScreen extends StatefulWidget {
  const ReportsScanLogsScreen({super.key});

  @override
  State<ReportsScanLogsScreen> createState() => _ReportsScanLogsScreenState();
}

class _ReportsScanLogsScreenState extends State<ReportsScanLogsScreen> {
  bool _showScans = false;
  ReportStatus? _statusFilter = ReportStatus.open;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return AdminPage(
      title: 'Reports & Scan Logs',
      onRefresh: state.loadAdminData,
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, icon: const Icon(Icons.flag_outlined), label: Text('User Reports (${state.openReportCount} open)')),
            const ButtonSegment(value: true, icon: Icon(Icons.policy_outlined), label: Text('Scan Logs')),
          ],
          selected: {_showScans},
          onSelectionChanged: (s) => setState(() => _showScans = s.first),
        ),
        const SizedBox(height: 12),
        if (_showScans) ..._scans(state) else ..._reports(context, state),
      ],
    );
  }

  List<Widget> _reports(BuildContext context, AppState state) {
    final list = state.reports.where((r) => _statusFilter == null || r.status == _statusFilter).toList();
    return [
      Wrap(
        spacing: 8,
        children: [
          for (final s in [null, ...ReportStatus.values])
            ChoiceChip(
              label: Text(s == null ? 'All' : s.name[0].toUpperCase() + s.name.substring(1)),
              selected: _statusFilter == s,
              onSelected: (_) => setState(() => _statusFilter = s),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (list.isEmpty)
        const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No reports here.', style: TextStyle(color: AppColors.textMuted)))),
      ...list.map((r) {
        final song = state.songById(r.songId);
        return Card(
          color: adminCardColor,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(r.type == 'Broken audio' ? Icons.volume_off : Icons.report_outlined, color: Color(0xFFEF6C00)),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${r.type} • ${r.songTitle}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    Text(timeAgo(r.createdAt), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 6),
                if (r.message.isNotEmpty) Text(r.message),
                Text('Reported by ${r.reportedBy}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if (song != null)
                      TextButton.icon(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Fix track'),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UploadSongScreen(existing: song))),
                      ),
                    if (r.status != ReportStatus.resolved)
                      TextButton.icon(
                        icon: const Icon(Icons.check_circle_outline, size: 18, color: adminGreen),
                        label: const Text('Resolve', style: TextStyle(color: adminGreen)),
                        onPressed: () => state.setReportStatus(r.id, ReportStatus.resolved),
                      ),
                    if (r.status == ReportStatus.open)
                      TextButton.icon(
                        icon: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
                        label: const Text('Dismiss', style: TextStyle(color: AppColors.textMuted)),
                        onPressed: () => state.setReportStatus(r.id, ReportStatus.dismissed),
                      ),
                    if (r.status != ReportStatus.open)
                      TextButton.icon(
                        icon: const Icon(Icons.undo, size: 18),
                        label: const Text('Reopen'),
                        onPressed: () => state.setReportStatus(r.id, ReportStatus.open),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
    ];
  }

  List<Widget> _scans(AppState state) {
    if (state.scanLogs.isEmpty) {
      return const [Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No scans yet.', style: TextStyle(color: AppColors.textMuted))))];
    }
    return state.scanLogs.map((s) {
      final (icon, color, label) = switch (s.result) {
        ScanResult.passed => (Icons.verified_outlined, adminGreen, 'PASSED'),
        ScanResult.flagged => (Icons.warning_amber, Color(0xFFEF6C00), 'FLAGGED'),
        ScanResult.failed => (Icons.gpp_bad_outlined, Color(0xFFE53935), 'FAILED'),
      };
      return Card(
        color: adminCardColor,
        child: ListTile(
          leading: Icon(icon, color: color),
          title: Text(s.songTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${s.scanType} • ${timeAgo(s.scannedAt)}\n${s.detail}'),
          isThreeLine: true,
          trailing: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        ),
      );
    }).toList();
  }
}
