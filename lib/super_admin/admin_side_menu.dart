import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Skeuomorphic Super Admin side menu: soft raised tiles that look pressed-in
/// when selected, a glossy embossed header badge, and a staggered slide-in
/// animation each time the menu opens.
class AdminSideMenu extends StatefulWidget {
  final List<(String label, IconData icon)> sections;
  final int selected;
  final ValueChanged<int> onSelect;
  final int openReports;
  final bool standalone;
  final VoidCallback onOpenUserApp;
  final VoidCallback onLogout;

  const AdminSideMenu({
    super.key,
    required this.sections,
    required this.selected,
    required this.onSelect,
    required this.openReports,
    required this.standalone,
    required this.onOpenUserApp,
    required this.onLogout,
  });

  @override
  State<AdminSideMenu> createState() => _AdminSideMenuState();
}

// Neumorphic surface tones.
const _panelTop = Color(0xFFEEF2F8);
const _panelBottom = Color(0xFFDCE3EE);
const _tileLight = Color(0xFFF6F8FC);
const _tileDark = Color(0xFFE2E8F1);
const _shadowDark = Color(0x8C9FB0C8);
const _shadowLight = Color(0xFFFFFFFF);

class _AdminSideMenuState extends State<AdminSideMenu> with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  /// Slide + fade for the item at [i] (later items start a little later).
  Widget _staggered(int i, Widget child) {
    final start = (0.08 * i).clamp(0.0, 0.6);
    final anim = CurvedAnimation(parent: _intro, curve: Interval(start, (start + 0.4).clamp(0.0, 1.0), curve: Curves.easeOutBack));
    return AnimatedBuilder(
      animation: anim,
      builder: (_, c) => Opacity(
        opacity: anim.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(-40 * (1 - anim.value), 0), child: c),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.sections.length;
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(28))),
      child: Container(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_panelTop, _panelBottom]),
          boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 30, offset: Offset(8, 0))],
        ),
        child: SafeArea(
          child: Column(
            children: [
              _staggered(0, const _Header()),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: n,
                  itemBuilder: (ctx, i) {
                    final (label, icon) = widget.sections[i];
                    return _staggered(
                      i + 1,
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: _MenuTile(
                          label: label,
                          icon: icon,
                          selected: widget.selected == i,
                          badge: label == 'Reports' && widget.openReports > 0 ? widget.openReports : 0,
                          onTap: () => widget.onSelect(i),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (widget.standalone)
                _staggered(
                  n + 1,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Column(
                      children: [
                        _MenuTile(label: 'Open user app', icon: Icons.headphones_rounded, selected: false, onTap: widget.onOpenUserApp),
                        const SizedBox(height: 12),
                        _LogoutButton(onTap: widget.onLogout),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: _raised(radius: 22),
      child: Row(
        children: [
          // Glossy gold badge.
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                center: Alignment(-0.35, -0.45),
                colors: [Color(0xFFFFF3C4), Color(0xFFFFC53D), Color(0xFFD48806)],
                stops: [0, 0.45, 1],
              ),
              boxShadow: [
                BoxShadow(color: const Color(0xFFD48806).withValues(alpha: 0.45), blurRadius: 10, offset: const Offset(0, 4)),
                const BoxShadow(color: _shadowLight, blurRadius: 4, offset: Offset(-2, -2)),
              ],
            ),
            child: const Icon(Icons.shield_rounded, color: Colors.white, size: 26, shadows: [Shadow(color: Color(0x66000000), blurRadius: 3, offset: Offset(0, 1))]),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Super Admin Studio',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.text,
                    // Engraved look: light edge under the letters.
                    shadows: [Shadow(color: _shadowLight, offset: Offset(0, 1))],
                  ),
                ),
                SizedBox(height: 2),
                Text('IsaiAlai control room', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _raised({double radius = 18}) => BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_tileLight, _tileDark]),
      border: Border.all(color: const Color(0xCCFFFFFF)),
      boxShadow: const [
        BoxShadow(color: _shadowLight, blurRadius: 10, offset: Offset(-5, -5)),
        BoxShadow(color: _shadowDark, blurRadius: 12, offset: Offset(5, 6)),
      ],
    );

BoxDecoration _pressed({double radius = 18}) => BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      // Darker at the top-left = light falls into a dip.
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFD3DCE8), Color(0xFFEEF2F8)]),
      border: Border.all(color: const Color(0x55FFFFFF)),
      boxShadow: const [BoxShadow(color: _shadowLight, blurRadius: 2, offset: Offset(1, 1))],
    );

class _MenuTile extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  const _MenuTile({required this.label, required this.icon, required this.selected, required this.onTap, this.badge = 0});

  @override
  State<_MenuTile> createState() => _MenuTileState();
}

class _MenuTileState extends State<_MenuTile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    final pressed = sel || _down;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: pressed ? _pressed() : _raised(),
          child: Row(
            children: [
              // Icon in a glossy bead: blue when selected, soft when not.
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: sel
                      ? const RadialGradient(
                          center: Alignment(-0.35, -0.45),
                          colors: [Color(0xFF9CC2FF), AppColors.accent, AppColors.accentDeep],
                          stops: [0, 0.5, 1],
                        )
                      : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_tileLight, _tileDark]),
                  boxShadow: sel
                      ? [BoxShadow(color: AppColors.accent.withValues(alpha: 0.45), blurRadius: 10, offset: const Offset(0, 4))]
                      : const [
                          BoxShadow(color: _shadowLight, blurRadius: 4, offset: Offset(-2, -2)),
                          BoxShadow(color: _shadowDark, blurRadius: 5, offset: Offset(2, 3)),
                        ],
                ),
                child: Icon(widget.icon, size: 18, color: sel ? Colors.white : AppColors.text70),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                    color: sel ? AppColors.accent : AppColors.text,
                    shadows: const [Shadow(color: _shadowLight, offset: Offset(0, 1))],
                  ),
                ),
              ),
              if (widget.badge > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(colors: [AppColors.hotSoft, AppColors.hot]),
                    boxShadow: [BoxShadow(color: AppColors.hot.withValues(alpha: 0.4), blurRadius: 6, offset: const Offset(0, 2))],
                  ),
                  child: Text('${widget.badge}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                ),
              // Glowing edge light on the selected tile.
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.only(left: 8),
                width: 6,
                height: sel ? 22 : 0,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: sel ? [BoxShadow(color: AppColors.accent.withValues(alpha: 0.7), blurRadius: 8)] : const [],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogoutButton extends StatefulWidget {
  final VoidCallback onTap;
  const _LogoutButton({required this.onTap});

  @override
  State<_LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends State<_LogoutButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          // Glossy red: bright top, deep bottom, highlight line.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _down ? const [Color(0xFFD12A3C), Color(0xFFF2364A)] : const [Color(0xFFFF6B79), Color(0xFFE02639)],
          ),
          border: Border.all(color: const Color(0x66FFFFFF)),
          boxShadow: _down
              ? const []
              : [
                  BoxShadow(color: AppColors.hot.withValues(alpha: 0.45), blurRadius: 12, offset: const Offset(0, 6)),
                  const BoxShadow(color: _shadowLight, blurRadius: 6, offset: Offset(-3, -3)),
                ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text('Log out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
          ],
        ),
      ),
    );
  }
}
