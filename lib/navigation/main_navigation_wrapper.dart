import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../models/user_role.dart';
import '../user/home_screen.dart';
import '../user/search_screen.dart';
import '../user/library_screen.dart';
import '../user/profile_screen.dart';
import '../user/widgets/song_options_sheet.dart' show promptText;
import '../super_admin/admin_studio_screen.dart';
import '../super_admin/upload_song_screen.dart';
import '../user/widgets/mini_player_widget.dart';
import '../user/widgets/now_playing_modal.dart';
import '../theme/app_colors.dart';
import '../services/update_service.dart';
import '../widgets/update_dialog.dart';

const _green = AppColors.accent;

/// Height of the floating bar.
const _barHeight = 62.0;

/// Space above the bar where the active tab's sphere rises.
const _overhang = 24.0;

/// Gap under the bar (on top of the phone's safe area) and at its sides.
const _bottomGap = 14.0;
const _sideGap = 14.0;

/// Tabs sit this far inside the pill, so the end tabs' notch leaves the
/// pill's rounded ends visible.
const _tabInset = 20.0;

class MainNavigationWrapper extends StatefulWidget {
  const MainNavigationWrapper({super.key});

  @override
  State<MainNavigationWrapper> createState() => _MainNavigationWrapperState();
}

class _MainNavigationWrapperState extends State<MainNavigationWrapper> {
  int _currentIndex = 0;

  // Open the full-screen player whenever the user starts a song, from any
  // screen in the app.
  late final AppState _appState = context.read<AppState>();
  late int _seenOpenRequests = _appState.playerOpenRequests;
  bool _playerOpen = false;

  @override
  void initState() {
    super.initState();
    _appState.addListener(_maybeOpenPlayer);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdate());
  }

  /// Once per launch: if a newer APK is on the server, offer it.
  Future<void> _checkForUpdate() async {
    final update = await UpdateService.checkOnLaunch();
    if (update != null && mounted) await showUpdateDialog(context, update);
  }

  @override
  void dispose() {
    _appState.removeListener(_maybeOpenPlayer);
    super.dispose();
  }

  void _maybeOpenPlayer() {
    if (_appState.playerOpenRequests == _seenOpenRequests) return;
    _seenOpenRequests = _appState.playerOpenRequests;
    if (_playerOpen || !mounted) return;
    _playerOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _playerOpen = false;
        return;
      }
      await showNowPlaying(context);
      _playerOpen = false;
    });
  }

  Future<void> _onPlus(bool isAdmin) async {
    final state = context.read<AppState>();
    await showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.playlist_add, color: _green),
              title: const Text('Create Playlist'),
              onTap: () async {
                Navigator.pop(ctx);
                final name = await promptText(context, title: 'New Playlist', hint: 'Playlist name');
                if (name == null || name.isEmpty || !mounted) return;
                state.createPlaylist(name);
                setState(() => _currentIndex = 2); // show it in Library
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(backgroundColor: _green, content: Text('Playlist "$name" created')),
                );
              },
            ),
            if (isAdmin)
              ListTile(
                leading: Icon(Icons.upload, color: Color(0xFFFF8F00)),
                title: const Text('Upload Track'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const UploadSongScreen()));
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    // The Admin Studio tab needs a real admin account, not just admin view.
    final isAdmin = appState.isAdminAccount && appState.currentRole == UserRole.admin;
    final safeBottom = MediaQuery.of(context).padding.bottom;

    final List<Widget> screens = [
      const HomeScreen(),
      const SearchScreen(),
      const LibraryScreen(),
      isAdmin ? const AdminStudioScreen() : const ProfileScreen(),
    ];

    final index = _currentIndex < screens.length ? _currentIndex : 0;

    void select(int idx) {
      // Refresh dashboard numbers each time the admin opens the studio.
      if (isAdmin && idx == 3 && _currentIndex != 3) appState.loadAdminData();
      setState(() => _currentIndex = idx);
    }

    return Scaffold(
      // Let pages scroll behind the see-through bar.
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: index, children: screens),
          Positioned(
            left: 8,
            right: 8,
            // Clear of the bar and the "+" button rising out of it.
            bottom: _overhang + _barHeight + safeBottom + _bottomGap + 6,
            child: const MiniPlayerWidget(),
          ),
        ],
      ),
      bottomNavigationBar: _CurvedNavBar(
        index: index,
        onSelect: select,
        onPlus: () => _onPlus(isAdmin),
        isAdmin: isAdmin,
        safeBottom: safeBottom,
      ),
    );
  }
}

/// Floating frosted-glass bar with a gap at the sides and bottom. The tab you
/// are on rises out of the bar as a glossy blue sphere; the "+" create
/// button sits in the bar like the others and only rises while tapped.
class _CurvedNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onPlus;
  final bool isAdmin;
  final double safeBottom;

  const _CurvedNavBar({
    required this.index,
    required this.onSelect,
    required this.onPlus,
    required this.isAdmin,
    required this.safeBottom,
  });

  @override
  Widget build(BuildContext context) {
    final totalHeight = _overhang + _barHeight + safeBottom + _bottomGap;
    return SizedBox(
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The floating glass pill, with a curved notch under the raised tab
          // that slides along when the tab changes.
          Positioned(
            left: _sideGap,
            right: _sideGap,
            top: _overhang,
            height: _barHeight,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _slotOf(index).toDouble()),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              builder: (ctx, slot, _) => LayoutBuilder(builder: (ctx, c) {
                final shape = _notchedPill(Size(c.maxWidth, _barHeight), slot);
                return Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _PillShadowPainter(shape))),
                    Positioned.fill(
                      child: ClipPath(
                        clipper: _PathClipper(shape),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xCCFFFFFF), Color(0xEBFFFFFF)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(child: CustomPaint(painter: _PillEdgePainter(shape))),
                  ],
                );
              }),
            ),
          ),
          // Tabs (drawn above the pill so the active one can rise out of it).
          Positioned(
            left: _sideGap + _tabInset,
            right: _sideGap + _tabInset,
            top: 0,
            height: _overhang + _barHeight,
            child: Row(
              children: [
                _NavItem(icon: Icons.home_rounded, label: 'Home', selected: index == 0, onTap: () => onSelect(0)),
                _NavItem(icon: Icons.search_rounded, label: 'Search', selected: index == 1, onTap: () => onSelect(1)),
                _NavItem(icon: Icons.add_rounded, label: 'Create', selected: false, isCreate: true, onTap: onPlus),
                _NavItem(icon: Icons.library_music_rounded, label: 'Library', selected: index == 2, onTap: () => onSelect(2)),
                isAdmin
                    ? _NavItem(
                        icon: Icons.admin_panel_settings_rounded,
                        label: 'Admin Studio',
                        selected: index == 3,
                        gold: true,
                        onTap: () => onSelect(3),
                      )
                    : _NavItem(icon: Icons.person_rounded, label: 'Profile', selected: index == 3, onTap: () => onSelect(3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One tab. Selected (or a pressed "+") = glossy sphere lifted above the bar.
class _NavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool isCreate;
  final bool gold;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.isCreate = false,
    this.gold = false,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _pressed = false;

  Future<void> _tap() async {
    if (widget.isCreate) {
      // "+" rises for a moment, then opens the create sheet.
      setState(() => _pressed = true);
      await Future.delayed(const Duration(milliseconds: 220));
      widget.onTap();
      if (mounted) setState(() => _pressed = false);
    } else {
      widget.onTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final up = widget.selected || _pressed;
    final sphere = widget.gold
        ? const [Color(0xFFFFE08A), Color(0xFFFFB300), Color(0xFFD48806)]
        : const [Color(0xFF9CC2FF), AppColors.accent, AppColors.accentDeep];
    final glow = widget.gold ? const Color(0xFFD48806) : AppColors.accent;
    return Expanded(
      child: Semantics(
        label: widget.label,
        selected: widget.selected,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _tap,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: _barHeight,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  width: up ? 50 : 40,
                  height: up ? 50 : 40,
                  transform: Matrix4.translationValues(0, up ? -_overhang + 2 : 0, 0),
                  transformAlignment: Alignment.center,
                  decoration: up
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(center: const Alignment(-0.3, -0.45), colors: sphere, stops: const [0, 0.55, 1]),
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [BoxShadow(color: glow.withValues(alpha: 0.45), blurRadius: 14, offset: const Offset(0, 6))],
                        )
                      : widget.isCreate
                          // Resting "+": a soft blue ring so it still reads as "create".
                          ? BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.accent.withValues(alpha: 0.10),
                              border: Border.all(color: AppColors.accent.withValues(alpha: 0.55), width: 1.5),
                            )
                          : const BoxDecoration(shape: BoxShape.circle),
                  child: Icon(
                    widget.icon,
                    size: up ? 26 : 24,
                    color: up ? Colors.white : (widget.isCreate ? AppColors.accent : AppColors.textMuted),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


/// Position of each tab in the row: Home, Search, (+), Library, Profile/Admin.
int _slotOf(int index) => switch (index) { 0 => 0, 1 => 1, 2 => 3, _ => 4 };

/// Rounded pill with a smooth circular notch at the top, centred on tab
/// [slot] (fractional while it slides).
Path _notchedPill(Size size, double slot) {
  final slotW = (size.width - _tabInset * 2) / 5;
  final cx = _tabInset + (slot + 0.5) * slotW;
  // The raised sphere (50 px) sits 9 px below the pill's top edge.
  const sphereRadius = 25.0, gap = 6.0, cy = 9.0;
  final guest = Rect.fromCircle(center: Offset(cx, cy), radius: sphereRadius + gap);
  final host = Offset.zero & size;
  final notched = const CircularNotchedRectangle().getOuterPath(host, guest);
  final pill = Path()..addRRect(RRect.fromRectAndRadius(host, Radius.circular(size.height / 2)));
  return Path.combine(PathOperation.intersect, notched, pill);
}

class _PathClipper extends CustomClipper<Path> {
  final Path path;
  _PathClipper(this.path);

  @override
  Path getClip(Size size) => path;

  @override
  bool shouldReclip(covariant _PathClipper old) => old.path != path;
}

class _PillShadowPainter extends CustomPainter {
  final Path path;
  _PillShadowPainter(this.path);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawShadow(path.shift(const Offset(0, 4)), AppColors.accent.withValues(alpha: 0.35), 10, true);
  }

  @override
  bool shouldRepaint(covariant _PillShadowPainter old) => old.path != path;
}

class _PillEdgePainter extends CustomPainter {
  final Path path;
  _PillEdgePainter(this.path);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.glassBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    // Faint outer hairline so the edge reads on light pages.
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x140E1A3B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _PillEdgePainter old) => old.path != path;
}
