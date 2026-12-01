import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'isai_logo_data.dart';

/// Logo colours (left -> right gradient), from the logo animation file.
class IsaiLogoPalette {
  final Color start;
  final Color end;
  const IsaiLogoPalette(this.start, this.end);

  /// App theme: blue into red-coral.
  static const brand = IsaiLogoPalette(Color(0xFF1E63E9), Color(0xFFF2364A));

  /// Terracotta coral into soft peach.
  static const terracotta = IsaiLogoPalette(Color(0xFFD97757), Color(0xFFF6C9A8));
  static const tealToPink = IsaiLogoPalette(Color(0xFF6DD5C8), Color(0xFFFF7AA8));
  static const electricBlue = IsaiLogoPalette(Color(0xFF00E5FF), Color(0xFF2979FF));
}

/// The IsaiAlai logo, drawn stroke by stroke like a pen (4.2 s), then a soft
/// shine keeps sweeping across it. Port of logo_numbered_stroke_order_animation.html.
///
/// [drawn] = true shows the finished logo straight away (small icons).
class IsaiLogo extends StatefulWidget {
  final double width;
  final IsaiLogoPalette palette;
  final bool drawn;
  final VoidCallback? onDrawn;

  /// Called once when 60% of the logo is drawn (e.g. to fade in a title).
  final VoidCallback? onMostlyDrawn;

  const IsaiLogo({
    super.key,
    this.width = 220,
    this.palette = IsaiLogoPalette.brand,
    this.drawn = false,
    this.onDrawn,
    this.onMostlyDrawn,
  });

  @override
  State<IsaiLogo> createState() => _IsaiLogoState();
}

class _LogoGeometry {
  static const int w = 320, h = 200;
  final Int32List pixels; // index into the 320x200 canvas
  final Float32List order; // 0..1: when the pen reaches this pixel
  final Float32List x; // 0..1: horizontal position (for the gradient)

  _LogoGeometry(this.pixels, this.order, this.x);

  static _LogoGeometry? _cached;

  static _LogoGeometry get instance => _cached ??= _build();

  static _LogoGeometry _build() {
    // Run-length rows: alternate off/on counts.
    final rows = isaiLogoMask.split('|')[1].split(';');
    final idx = <int>[];
    for (var y = 0; y < rows.length && y < h; y++) {
      var on = false, x = 0;
      for (final n in rows[y].split(',')) {
        final c = int.parse(n);
        if (on) {
          for (var i = 0; i < c; i++) {
            idx.add(y * w + x + i);
          }
        }
        x += c;
        on = !on;
      }
    }

    // Stroke segments in canvas space, with distance along the whole path.
    const gap = 6.0;
    final segs = <List<double>>[]; // ax, ay, dx, dy, len2, len, startAlongStroke, strokeStart
    var cum = 0.0;
    for (final stroke in isaiLogoStrokes) {
      final pts = stroke.map((p) => Offset((p.dx - 180) * isaiLogoScale, (p.dy - 460) * isaiLogoScale)).toList();
      final strokeStart = cum;
      var along = 0.0;
      for (var a = 0; a < pts.length - 1; a++) {
        final dx = pts[a + 1].dx - pts[a].dx, dy = pts[a + 1].dy - pts[a].dy;
        final l2 = dx * dx + dy * dy;
        final l = math.sqrt(l2);
        segs.add([pts[a].dx, pts[a].dy, dx, dy, l2 == 0 ? 1 : l2, l, along, strokeStart]);
        along += l;
      }
      cum += along + gap;
    }

    // Each pixel is revealed when the pen passes its nearest stroke point.
    final order = Float32List(idx.length), xs = Float32List(idx.length);
    for (var k = 0; k < idx.length; k++) {
      final px = (idx[k] % w).toDouble(), py = (idx[k] ~/ w).toDouble();
      var best = double.infinity, bestT = 0.0;
      for (final s in segs) {
        var t = ((px - s[0]) * s[2] + (py - s[1]) * s[3]) / s[4];
        t = t < 0 ? 0 : (t > 1 ? 1 : t);
        final qx = s[0] + t * s[2] - px, qy = s[1] + t * s[3] - py;
        final d = qx * qx + qy * qy;
        if (d < best) {
          best = d;
          bestT = s[7] + s[6] + t * s[5];
        }
      }
      order[k] = math.min(1, bestT / cum);
      xs[k] = px / w;
    }
    return _LogoGeometry(Int32List.fromList(idx), order, xs);
  }
}

class _IsaiLogoState extends State<IsaiLogo> with SingleTickerProviderStateMixin {
  static const _drawMs = 4200, _shineMs = 2600, _band = 0.05;

  late final Ticker _ticker = createTicker(_tick);
  final _geo = _LogoGeometry.instance;
  final _rgba = Uint8List(_LogoGeometry.w * _LogoGeometry.h * 4);
  ui.Image? _image;
  bool _decoding = false;
  bool _reported = false;
  bool _reportedMostly = false;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _image?.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    if (_decoding) return; // skip a frame instead of queueing work
    final el = elapsed.inMilliseconds + (widget.drawn ? _drawMs : 0);
    final t = math.min(1.0, el / _drawMs);
    if (t >= 0.6 && !_reportedMostly) {
      _reportedMostly = true;
      widget.onMostlyDrawn?.call();
    }
    if (t >= 1 && !_reported) {
      _reported = true;
      widget.onDrawn?.call();
    }
    _paint(el, t);
  }

  void _paint(int el, double t) {
    final T = t * (1 + _band);
    final a = widget.palette.start, b = widget.palette.end;
    final ar = (a.r * 255), ag = (a.g * 255), ab = (a.b * 255);
    final br = (b.r * 255), bg = (b.g * 255), bb = (b.b * 255);
    final shine = t >= 1 ? ((el - _drawMs) % _shineMs) / _shineMs * 1.5 - 0.25 : -9.0;
    final data = _rgba..fillRange(0, _rgba.length, 0);
    final g = _geo;
    for (var k = 0; k < g.pixels.length; k++) {
      final dd = g.order[k];
      if (dd > T) continue;
      final alpha = math.min(1.0, (T - dd) / 0.01);
      final u = g.x[k];
      var r = ar + (br - ar) * u, gr = ag + (bg - ag) * u, bl = ab + (bb - ab) * u;
      // White flash right behind the pen, then the shine sweep.
      var w = T - dd < _band ? (1 - (T - dd) / _band) * 0.85 : 0.0;
      if (shine > -5) {
        final sh = 0.45 * math.exp(-math.pow(u - shine, 2) / 0.012);
        if (sh > w) w = sh;
      }
      r += (255 - r) * w;
      gr += (255 - gr) * w;
      bl += (255 - bl) * w;
      final p = g.pixels[k] * 4;
      data[p] = r.round();
      data[p + 1] = gr.round();
      data[p + 2] = bl.round();
      data[p + 3] = (255 * alpha).round();
    }
    _decoding = true;
    ui.decodeImageFromPixels(data, _LogoGeometry.w, _LogoGeometry.h, ui.PixelFormat.rgba8888, (img) {
      _decoding = false;
      if (!mounted) {
        img.dispose();
        return;
      }
      final old = _image;
      setState(() => _image = img);
      old?.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.width * _LogoGeometry.h / _LogoGeometry.w;
    return SizedBox(
      width: widget.width,
      height: height,
      child: _image == null ? null : RawImage(image: _image, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
    );
  }
}
