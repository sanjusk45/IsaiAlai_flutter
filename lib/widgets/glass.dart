import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Frosted-glass panel: blurs what is behind it, with a soft white tint,
/// a bright hairline edge and a gentle shadow (glassmorphism).
class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double blur;
  final Color tint;
  final EdgeInsetsGeometry? padding;
  final bool shadow;
  final BoxShape shape;

  const Glass({
    super.key,
    required this.child,
    this.radius = 20,
    this.blur = 18,
    this.tint = AppColors.glass,
    this.padding,
    this.shadow = true,
    this.shape = BoxShape.rectangle,
  });

  @override
  Widget build(BuildContext context) {
    final circle = shape == BoxShape.circle;
    final border = circle ? null : BorderRadius.circular(radius);
    final panel = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          shape: shape,
          borderRadius: border,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tint, tint.withValues(alpha: tint.a * 0.7)],
          ),
          border: Border.all(color: AppColors.glassBorder, width: 1),
        ),
        child: child,
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: border,
        boxShadow: shadow
            ? [BoxShadow(color: AppColors.accent.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 8))]
            : null,
      ),
      child: circle ? ClipOval(child: panel) : ClipRRect(borderRadius: border!, child: panel),
    );
  }
}

/// Light page backdrop: soft blue-white with faint blue and coral glows,
/// so glass panels have something to blur.
class GlowBackground extends StatelessWidget {
  final Widget child;
  const GlowBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.bg)),
        Positioned(
          top: -120,
          right: -100,
          child: _glow(AppColors.accentSoft.withValues(alpha: 0.28), 320),
        ),
        Positioned(
          top: 260,
          left: -140,
          child: _glow(AppColors.hotSoft.withValues(alpha: 0.18), 300),
        ),
        Positioned(
          bottom: -140,
          right: -80,
          child: _glow(AppColors.accent.withValues(alpha: 0.14), 360),
        ),
        Positioned.fill(child: child),
      ],
    );
  }

  static Widget _glow(Color c, double size) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)])),
        ),
      );
}
