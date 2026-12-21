import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'admin_side_menu.dart';
import 'album_playlist_curator_screen.dart';
import 'artist_genre_manager_screen.dart';
import 'catalog_manager_screen.dart';
import 'dashboard_overview_screen.dart';
import 'download_gallery_screen.dart';
import 'movies_manager_screen.dart';
import 'reports_scan_logs_screen.dart';
import 'user_management_screen.dart';

class _Section {
  final String label;
  final IconData icon;
  final Widget page;
  const _Section(this.label, this.icon, this.page);
}

/// Super Admin panel. Only a ☰ menu icon in the top bar; the sections
/// (Dashboard, Catalog, ...) live in a side menu.
/// [standalone] is the web console at `/admin` (own logout, no user app tabs).
class AdminStudioScreen extends StatefulWidget {
  final bool standalone;
  const AdminStudioScreen({super.key, this.standalone = false});

  @override
  State<AdminStudioScreen> createState() => _AdminStudioScreenState();
}

class _AdminStudioScreenState extends State<AdminStudioScreen> {
  static const _sections = [
    _Section('Dashboard', Icons.dashboard_outlined, DashboardOverviewScreen()),
    _Section('Catalog', Icons.library_music_outlined, CatalogManagerScreen()),
    _Section('Albums & Playlists', Icons.album_outlined, AlbumPlaylistCuratorScreen()),
    _Section('Artists & Genres', Icons.mic_external_on_outlined, ArtistGenreManagerScreen()),
    _Section('Movies', Icons.movie_outlined, MoviesManagerScreen()),
    _Section('Users', Icons.people_outline, UserManagementScreen()),
    _Section('Reports', Icons.flag_outlined, ReportsScanLogsScreen()),
    _Section('Downloads', Icons.download_for_offline_outlined, DownloadGalleryScreen()),
  ];

  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AppState>().loadAdminData());
  }

  Future<void> _logout() async {
    final state = context.read<AppState>();
    await state.logout();
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  Widget _drawer(BuildContext context, AppState state) => AdminSideMenu(
        sections: [for (final s in _sections) (s.label, s.icon)],
        selected: _index,
        openReports: state.openReportCount,
        standalone: widget.standalone,
        onSelect: (i) {
          setState(() => _index = i);
          Navigator.pop(context); // close the side menu
        },
        onOpenUserApp: () {
          Navigator.pop(context);
          Navigator.pushNamed(context, '/main');
        },
        onLogout: () {
          Navigator.pop(context);
          _logout();
        },
      );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final section = _sections[_index];

    return Scaffold(
      drawer: _drawer(context, state),
      appBar: AppBar(
        // Only the ☰ icon; the sections are in the side menu.
        leading: Builder(
          builder: (ctx) => IconButton(
            tooltip: 'Menu',
            icon: state.openReportCount > 0
                ? Badge(smallSize: 8, child: const Icon(Icons.menu))
                : const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            const Icon(Icons.security, color: Colors.amber, size: 20),
            const SizedBox(width: 8),
            Flexible(child: Text(section.label, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          if (state.adminLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
        ],
      ),
      body: IndexedStack(index: _index, children: _sections.map((s) => s.page).toList()),
    );
  }
}
