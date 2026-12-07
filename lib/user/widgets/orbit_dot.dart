import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';

/// A glowing dot that circles the cover where the 8D sound is right now: left
/// and right match the ears; the bottom is in front of you, the top behind.
/// Draws nothing while 8D is off.
class OrbitDot extends StatefulWidget {
  /// Half the width of the path the dot follows.
  final double radius;

  /// Follow a rounded square (album image) instead of a circle.
  final bool square;

  const OrbitDot({super.key, required this.radius, this.square = false});

  @override
  State<OrbitDot> createState() => _OrbitDotState();
}

class _OrbitDotState extends State<OrbitDot> with SingleTickerProviderStateMixin {
  late final AppState _state = context.read<AppState>();
  late final Ticker _ticker = createTicker((_) => _turn.value = _state.orbitTurn);
  final ValueNotifier<double> _turn = ValueNotifier(0);

  @override
  void dispose() {
    _ticker.dispose();
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = context.select<AppState, bool>((s) => s.is8dPlaying);
    final moving = context.select<AppState, bool>((s) => s.isPlaying);
    if (on && moving && !_ticker.isActive) _ticker.start();
    if ((!on || !moving) && _ticker.isActive) _ticker.stop();

    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.radius * 2,
          child: on ? CustomPaint(painter: _OrbitPainter(_turn, widget.square)) : null,
        ),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  final ValueNotifier<double> turn;
  final bool square;
  _OrbitPainter(this.turn, this.square) : super(repaint: turn);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    Offset at(double t) {
      final a = t * 2 * math.pi;
      var x = -math.sin(a), y = math.cos(a); // 0 bottom, 0.25 left, 0.5 top, 0.75 right
      if (square) {
        // Push the circle out into a rounded square.
        final k = math.pow(math.pow(x.abs(), 10) + math.pow(y.abs(), 10), -0.1).toDouble();
        x *= k;
        y *= k;
      }
      return c + Offset(x, y) * r;
    }

    // Comet tail.
    for (var i = 18; i >= 1; i--) {
      final f = 1 - i / 19;
      canvas.drawCircle(at(turn.value - i * 0.006), 1.5 + 4.5 * f, Paint()..color = AppColors.accent.withValues(alpha: 0.35 * f));
    }
    final p = at(turn.value);
    canvas.drawCircle(
        p,
        15,
        Paint()
          ..color = AppColors.accent.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawCircle(p, 8, Paint()..color = AppColors.accent);
    canvas.drawCircle(p, 4, Paint()..color = AppColors.surface);
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter old) => old.square != square || old.turn != turn;
}
