import 'package:flutter/painting.dart';

/// IsaiAlai light "glass" palette: soft blue-white background, navy text,
/// blue for main actions and red-coral for likes, waves and 8D.
/// Use these instead of hard-coded colours so the app stays consistent.
class AppColors {
  AppColors._();

  /// Page background (soft blue-white).
  static const bg = Color(0xFFF3F6FC);

  /// Cards, sheets, inputs (white).
  static const surface = Color(0xFFFFFFFF);

  /// A step darker than [surface] (tracks, selected rows, chips).
  static const surfaceHigh = Color(0xFFE6EDF8);

  /// Primary blue: play buttons, Play Now, See All, active tab.
  static const accent = Color(0xFF1E63E9);

  /// Deeper blue for gradients and pressed states.
  static const accentDeep = Color(0xFF0B3FB8);

  /// Light blue for gradient highlights.
  static const accentSoft = Color(0xFF6EA2FF);

  /// Red-coral: like, progress, sound wave, 8D pill.
  static const hot = Color(0xFFF2364A);

  /// Lighter coral for gradients.
  static const hotSoft = Color(0xFFFF7A8A);

  /// Navy: primary text and icons.
  static const text = Color(0xFF0E1A3B);

  /// Secondary text.
  static const textMuted = Color(0xFF5E6B85);

  /// Navy at lower strengths (replace white70/54/... from the dark theme).
  static const text70 = Color(0xB30E1A3B);
  static const text60 = Color(0x990E1A3B);
  static const text54 = Color(0x8A0E1A3B);
  static const text38 = Color(0x610E1A3B);
  static const text24 = Color(0x3D0E1A3B);
  static const text12 = Color(0x1F0E1A3B);
  static const text10 = Color(0x1A0E1A3B);

  /// Text/icons placed on the blue or red accent.
  static const onAccent = Color(0xFFFFFFFF);

  /// Text placed over photos (banners, genre cards, badges).
  static const onImage = Color(0xFFFFFFFF);

  /// Hairlines and dividers.
  static const divider = Color(0x1A0E1A3B);

  /// Frosted glass fill and edge.
  static const glass = Color(0x99FFFFFF);
  static const glassStrong = Color(0xCCFFFFFF);
  static const glassBorder = Color(0xE6FFFFFF);

  static const accentGradient = LinearGradient(colors: [accentDeep, accent, accentSoft]);
  static const hotGradient = LinearGradient(colors: [hot, hotSoft]);

  /// Progress: red at the start fading to blue.
  static const progressGradient = LinearGradient(colors: [hot, Color(0xFFB86FD8), accent]);
}
