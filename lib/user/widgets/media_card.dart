import 'package:flutter/material.dart';
import 'cover_image.dart';
import '../../theme/app_colors.dart';

/// Square artwork card used in the horizontal rows on Home, Artist and Search.
class MediaCard extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool circle;
  final double size;

  /// Rank shown in a blue corner badge (Trending).
  final int? rank;

  /// Small play button on the artwork (songs).
  final bool showPlay;

  /// Small "8D" tag (song can play with 8D surround).
  final bool badge8d;

  const MediaCard({
    super.key,
    required this.imageUrl,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.circle = false,
    this.size = 135,
    this.rank,
    this.showPlay = true,
    this.badge8d = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        child: Column(
          crossAxisAlignment: circle ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: circle ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: circle ? null : BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.12), blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: Stack(
                children: [
                  CoverImage(imageUrl, width: size, height: size, borderRadius: BorderRadius.circular(16), circle: circle,
                      placeholderIcon: circle ? Icons.person : Icons.music_note),
                  if (rank != null)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                        child: Text('$rank', style: const TextStyle(color: AppColors.onAccent, fontSize: 12, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  if (badge8d && rank == null)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(4, 2, 7, 2),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.glassBorder.withValues(alpha: 0.6)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.surround_sound_rounded, size: 12, color: AppColors.onImage),
                            SizedBox(width: 3),
                            Text('8D', style: TextStyle(color: AppColors.onImage, fontSize: 10, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                  if (showPlay && !circle)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.accent,
                          border: Border.all(color: AppColors.glassBorder, width: 1.5),
                          boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.4), blurRadius: 8, offset: const Offset(0, 3))],
                        ),
                        child: const Icon(Icons.play_arrow_rounded, color: AppColors.onAccent, size: 20),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.text)),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;

  /// Shows a blue "See All →" link on the right.
  final VoidCallback? onSeeAll;
  final IconData? icon;
  const SectionTitle(this.text, {super.key, this.onSeeAll, this.icon});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Row(
          children: [
            if (icon != null) ...[Icon(icon, color: AppColors.accent, size: 20), const SizedBox(width: 6)],
            Expanded(child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.text))),
            if (onSeeAll != null)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onSeeAll,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    children: [
                      Text('See all', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 14)),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded, color: AppColors.accent, size: 20),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
}

/// Horizontal list of [MediaCard]s.
class MediaRow extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final double height;
  const MediaRow({super.key, required this.itemCount, required this.itemBuilder, this.height = 200});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: itemCount,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: itemBuilder,
        ),
      );
}

/// Green "Play All" + outlined "Shuffle" buttons for detail pages.
class PlayShuffleButtons extends StatelessWidget {
  final VoidCallback? onPlay;
  final VoidCallback? onShuffle;
  const PlayShuffleButtons({super.key, required this.onPlay, required this.onShuffle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            icon: const Icon(Icons.play_arrow, color: AppColors.onAccent),
            label: const Text('Play All', style: TextStyle(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
            onPressed: onPlay,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              side: const BorderSide(color: AppColors.accent),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            icon: const Icon(Icons.shuffle, color: AppColors.accent),
            label: const Text('Shuffle', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
            onPressed: onShuffle,
          ),
        ),
      ],
    );
  }
}
