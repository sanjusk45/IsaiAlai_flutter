import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';

/// Progress / like colour (red-coral).
const playerPink = AppColors.hot;

/// Curved row of equalizer bars that doubles as the seek bar: pink up to
/// the current position, grey after it. Tap or drag to seek.
class ArcBarsProgress extends StatefulWidget {
  final double height;

  /// How high the curve rises in the middle.
  final double sag;

  /// Called with the fraction (0–1) being shown, including while dragging,
  /// so time labels can follow the finger.
  final ValueChanged<double>? onFraction;

  const ArcBarsProgress({super.key, this.height = 58, this.sag = 18, this.onFraction});

  @override
  State<ArcBarsProgress> createState() => _ArcBarsProgressState();
}

class _ArcBarsProgressState extends State<ArcBarsProgress> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final song = state.currentSong;
    if (song == null) return SizedBox(height: widget.height);

    final totalMs = state.currentDuration.inMilliseconds;
    final played = totalMs > 0 ? (state.currentPosition.inMilliseconds / totalMs).clamp(0.0, 1.0) : 0.0;
    final fraction = _drag ?? played;

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(builder: (ctx, c) {
        const inset = 10.0;
        double toFraction(Offset p) => ((p.dx - inset) / (c.maxWidth - inset * 2)).clamp(0.0, 1.0);
        void seek(double f) {
          setState(() => _drag = null);
          if (totalMs > 0) state.seekTo(Duration(milliseconds: (f * totalMs).round()));
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => seek(toFraction(d.localPosition)),
          onHorizontalDragUpdate: (d) {
            final f = toFraction(d.localPosition);
            setState(() => _drag = f);
            widget.onFraction?.call(f);
          },
          onHorizontalDragEnd: (_) => seek(_drag ?? played),
          child: CustomPaint(
            size: Size(c.maxWidth, widget.height),
            painter: _ArcBarsPainter(
              fraction: fraction,
              inset: inset,
              sag: widget.sag,
              seed: song.id.hashCode,
              // Bars breathe gently while playing.
              phase: state.isPlaying ? state.currentPosition.inMilliseconds / 260.0 : 0,
            ),
          ),
        );
      }),
    );
  }
}

class _ArcBarsPainter extends CustomPainter {
  final double fraction;
  final double inset;
  final double sag;
  final int seed;
  final double phase;

  _ArcBarsPainter({required this.fraction, required this.inset, required this.sag, required this.seed, required this.phase});

  static const _bars = 56;

  @override
  void paint(Canvas canvas, Size size) {
    final left = inset;
    final right = size.width - inset;
    final baseY = size.height - 4;
    final chord = right - left;
    final radius = (chord * chord / 4 + sag * sag) / (2 * sag);
    final center = Offset(size.width / 2, baseY - sag + radius);
    final start = math.atan2(baseY - center.dy, left - center.dx);
    final end = math.atan2(baseY - center.dy, right - center.dx);
    final sweep = end - start;

    // Stable "waveform" per song.
    final rnd = math.Random(seed);
    final base = List.generate(_bars, (i) {
      final shape = 0.35 + 0.65 * math.sin(i / _bars * math.pi);
      return (0.35 + rnd.nextDouble() * 0.65) * shape;
    });

    final barWidth = math.max(2.2, chord / _bars * 0.45);
    final playedPaint = Paint()
      ..color = playerPink
      ..strokeWidth = barWidth
      ..strokeCap = StrokeCap.round;
    final restPaint = Paint()
      ..color = AppColors.text24
      ..strokeWidth = barWidth
      ..strokeCap = StrokeCap.round;

    final maxBar = size.height - sag - 10;
    for (var i = 0; i < _bars; i++) {
      final t = (i + 0.5) / _bars;
      final a = start + sweep * t;
      final dir = Offset(math.cos(a), math.sin(a));
      final foot = center + dir * radius;
      final wobble = phase == 0 ? 1.0 : 0.8 + 0.2 * math.sin(phase + i * 0.7);
      final h = math.max(3.0, base[i] * maxBar * wobble);
      canvas.drawLine(foot, foot + dir * h, t <= fraction ? playedPaint : restPaint);
    }

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      sweep,
      false,
      Paint()
        ..color = AppColors.text12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final ta = start + sweep * fraction;
    final thumb = center + Offset(math.cos(ta), math.sin(ta)) * radius;
    canvas.drawCircle(thumb, 7, Paint()..color = playerPink.withValues(alpha: 0.3));
    canvas.drawCircle(thumb, 4.5, Paint()..color = playerPink);
  }

  @override
  bool shouldRepaint(covariant _ArcBarsPainter old) =>
      old.fraction != fraction || old.phase != phase || old.seed != seed || old.sag != sag || old.inset != inset;
}
