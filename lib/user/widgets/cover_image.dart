import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Artwork that works for network URLs, picked files (`file://`) and inline
/// `data:` URIs, and shows a placeholder instead of a red error box when the
/// image fails to load.
class CoverImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final IconData placeholderIcon;
  final bool circle;

  const CoverImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.borderRadius = BorderRadius.zero,
    this.placeholderIcon = Icons.music_note,
    this.circle = false,
  });

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: AppColors.surface,
        alignment: Alignment.center,
        child: Icon(placeholderIcon, color: AppColors.text38, size: (width ?? 48) * 0.4),
      );

  Widget _image() {
    if (url.isEmpty) return _placeholder();
    Widget errorBuilder(BuildContext _, Object __, StackTrace? ___) => _placeholder();
    if (url.startsWith('data:')) {
      try {
        final bytes = base64Decode(url.substring(url.indexOf(',') + 1));
        return Image.memory(bytes, width: width, height: height, fit: BoxFit.cover, errorBuilder: errorBuilder);
      } catch (_) {
        return _placeholder();
      }
    }
    if (url.startsWith('file:')) {
      if (kIsWeb) return _placeholder();
      return Image.file(File(Uri.parse(url).toFilePath()), width: width, height: height, fit: BoxFit.cover, errorBuilder: errorBuilder);
    }
    return Image.network(
      url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: errorBuilder,
      loadingBuilder: (ctx, child, progress) => progress == null ? child : _placeholder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (circle) return ClipOval(child: _image());
    return ClipRRect(borderRadius: borderRadius, child: _image());
  }
}
