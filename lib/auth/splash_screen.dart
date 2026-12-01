import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/glass.dart';
import '../widgets/isai_logo.dart';
import 'dart:math' as math;
import '../theme/app_colors.dart';

/// Animated splash: the IsaiAlai logo draws itself stroke by stroke, the
/// name fades in, then the app opens (login, user app or Admin Studio).
/// Tap anywhere to skip the animation.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _logoDone = Completer<void>();
  bool _showName = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final state = context.read<AppState>();
    await Future.wait([state.bootstrap(), _logoDone.future]);
    // A short moment to see the finished logo.
    await Future.delayed(const Duration(milliseconds: 500));
    _go();
  }

  Future<void> _skip() async {
    if (!_logoDone.isCompleted) _logoDone.complete();
  }

  void _go() {
    if (!mounted || _left) return;
    _left = true;
    final state = context.read<AppState>();
    Navigator.pushReplacementNamed(
        context,
        !state.isLoggedIn
            ? '/login'
            : (state.isAdminAccount ? '/admin' : '/main'));
  }

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.of(context).size.width * 0.7).clamp(180.0, 340.0);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlowBackground(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _skip,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IsaiLogo(
                  width: width,
                  // Name fades in while the last strokes are drawn.
                  onMostlyDrawn: () {
                    if (mounted) setState(() => _showName = true);
                  },
                  onDrawn: () {
                    if (!_logoDone.isCompleted) _logoDone.complete();
                  },
                ),
                const SizedBox(height: 8),
                // Flowing light-wave ribbons under the logo.
                SizedBox(
                    width: width * 1.25,
                    height: 70,
                    child: const _SplashWave()),
                const SizedBox(height: 12),
                AnimatedOpacity(
                  opacity: _showName ? 1 : 0,
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOut,
                  child: AnimatedSlide(
                    offset: _showName ? Offset.zero : const Offset(0, 0.3),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOut,
                    child: const Column(
                      children: [
                        Text(
                          'IsaiAlai • இசையலை',
                          style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: AppColors.text,
                              letterSpacing: 0.3),
                        ),
                        SizedBox(height: 6),
                        Text('Tamil Hits • Anytime, Anywhere',
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Glowing sine ribbons (blue, violet, coral) that flow and swell.
class _SplashWave extends StatefulWidget {
  const _SplashWave();

  @override
  State<_SplashWave> createState() => _SplashWaveState();
}

class _SplashWaveState extends State<_SplashWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _RibbonPainter(_c.value)),
      );
}

class _RibbonPainter extends CustomPainter {
  final double t;
  _RibbonPainter(this.t);

  static const _ribbons = [
    (AppColors.accent, 1.0, 0.0),
    (Color(0xFF8E5CF6), 1.3, 1.2),
    (AppColors.hot, 0.8, 2.3),
    (AppColors.accentSoft, 1.6, 3.4),
    (AppColors.hotSoft, 1.15, 4.4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final phase = t * math.pi * 2;
    for (final (color, freq, offset) in _ribbons) {
      final path = Path();
      for (double x = 0; x <= size.width; x += 2) {
        final u = x / size.width;
        // Fade to a point at both ends, swell in the middle.
        final env = math.sin(u * math.pi) *
            (0.55 + 0.45 * math.sin(phase + offset + u * 4));
        final y = mid +
            math.sin(u * math.pi * 2 * 2.2 * freq + phase * 2 + offset) *
                env *
                mid *
                0.9;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RibbonPainter old) => old.t != t;
}
