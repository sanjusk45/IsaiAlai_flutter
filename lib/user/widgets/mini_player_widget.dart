import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/song.dart';
import '../../state/app_state.dart';
import '../lyrics_queue_screen.dart';
import 'arc_bars_progress.dart';
import 'now_playing_modal.dart';
import 'cover_image.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glass.dart';


/// Bottom player: the compact curved bar, for every song. Tapping it opens
/// the full-screen player.
class MiniPlayerWidget extends StatelessWidget {
  const MiniPlayerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final song = state.currentSong;
    if (song == null) return const SizedBox.shrink();
    return _ArcBarPlayer(song: song);
  }
}

// ===========================================================================
// Shared pieces used by the picture-style full player
// ===========================================================================
/// Title + artist in the middle, current time (pink) left, total time right.
class TitleWithTimes extends StatelessWidget {
  final Song song;
  final double titleSize;
  const TitleWithTimes({super.key, required this.song, this.titleSize = 16});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: 44,
          child: Text(formatDuration(state.currentPosition),
              style: const TextStyle(color: playerPink, fontSize: 11, fontWeight: FontWeight.w600)),
        ),
        Expanded(
          child: Column(
            children: [
              Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: titleSize)),
              const SizedBox(height: 2),
              Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.text54, fontSize: titleSize * 0.75)),
            ],
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(formatDuration(state.currentDuration), textAlign: TextAlign.right,
              style: const TextStyle(color: AppColors.text54, fontSize: 11)),
        ),
      ],
    );
  }
}

class PinkPlayButton extends StatelessWidget {
  final double size;
  final bool isPlaying;
  final VoidCallback onTap;
  const PinkPlayButton({super.key, required this.size, required this.isPlaying, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [AppColors.accentSoft, AppColors.accent, AppColors.accentDeep], stops: [0, 0.55, 1], center: Alignment(-0.3, -0.4)),
          border: Border.all(color: AppColors.glassBorder, width: 3),
          boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.45), blurRadius: 22, offset: const Offset(0, 8))],
        ),
        child: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: AppColors.onAccent, size: size * 0.5),
      ),
    );
  }
}

class LyricsLink extends StatelessWidget {
  const LyricsLink({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LyricsQueueScreen(initialTab: 0))),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.keyboard_arrow_up, color: playerPink, size: 16),
            Text('Lyrics', style: TextStyle(color: AppColors.text54, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// Compact curved bar (all other songs)
// ===========================================================================
const _remaining = Color(0xFFC9D4E8);

class _ArcBarPlayer extends StatefulWidget {
  final Song song;
  const _ArcBarPlayer({required this.song});

  @override
  State<_ArcBarPlayer> createState() => _ArcBarPlayerState();
}

class _ArcBarPlayerState extends State<_ArcBarPlayer> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final song = widget.song;
    final totalMs = state.currentDuration.inMilliseconds;
    final played = totalMs > 0 ? (state.currentPosition.inMilliseconds / totalMs).clamp(0.0, 1.0) : 0.0;
    final fraction = _drag ?? played;
    return Glass(
      radius: 22,
      tint: AppColors.glassStrong,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showNowPlaying(context),
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) < -200) showNowPlaying(context);
                },
                child: Padding(
                  // Keep the title clear of the close button.
                  padding: const EdgeInsets.only(right: 30),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.18), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: CoverImage(song.coverUrl, width: 52, height: 52, borderRadius: BorderRadius.circular(12)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(song.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.text)),
                            const SizedBox(height: 2),
                            Text(song.artist,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: -6,
                top: -6,
                child: IconButton(
                  tooltip: 'Close player',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, color: AppColors.text54, size: 20),
                  onPressed: state.closePlayer,
                ),
              ),
            ],
          ),
          SizedBox(
            height: 76,
            child: LayoutBuilder(builder: (ctx, c) {
              const inset = 14.0;
              double toFraction(Offset p) => ((p.dx - inset) / (c.maxWidth - inset * 2)).clamp(0.0, 1.0);
              void seek(double f) {
                setState(() => _drag = null);
                if (totalMs > 0) state.seekTo(Duration(milliseconds: (f * totalMs).round()));
              }

              return Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (d) => seek(toFraction(d.localPosition)),
                      onHorizontalDragUpdate: (d) => setState(() => _drag = toFraction(d.localPosition)),
                      onHorizontalDragEnd: (_) => seek(_drag ?? played),
                      child: CustomPaint(painter: _DomePainter(fraction: fraction, inset: inset)),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    bottom: 0,
                    child: Text(formatDuration(Duration(milliseconds: (fraction * totalMs).round())),
                        style: const TextStyle(color: AppColors.text54, fontSize: 11)),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Text(formatDuration(state.currentDuration), style: const TextStyle(color: AppColors.text54, fontSize: 11)),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 4,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(icon: const Icon(Icons.skip_previous_rounded, color: AppColors.text54, size: 26), onPressed: state.previousTrack),
                        const SizedBox(width: 18),
                        GestureDetector(
                          onTap: state.togglePlayPause,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.accent,
                              boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))],
                            ),
                            child: Icon(state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: AppColors.onAccent, size: 28),
                          ),
                        ),
                        const SizedBox(width: 18),
                        IconButton(icon: const Icon(Icons.skip_next_rounded, color: AppColors.text54, size: 26), onPressed: state.nextTrack),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _DomePainter extends CustomPainter {
  final double fraction;
  final double inset;
  _DomePainter({required this.fraction, required this.inset});

  @override
  void paint(Canvas canvas, Size size) {
    final left = inset;
    final right = size.width - inset;
    final baseY = size.height - 16;
    final chord = right - left;
    final sag = size.height * 0.62;
    final radius = (chord * chord / 4 + sag * sag) / (2 * sag);
    final center = Offset(size.width / 2, baseY - sag + radius);
    final start = math.atan2(baseY - center.dy, left - center.dx);
    final end = math.atan2(baseY - center.dy, right - center.dx);
    final sweep = end - start;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final playedSweep = sweep * fraction;

    canvas.drawArc(
      rect,
      start + playedSweep,
      sweep - playedSweep,
      false,
      Paint()
        ..color = _remaining.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    if (playedSweep > 0) {
      canvas.drawArc(
        rect,
        start,
        playedSweep,
        false,
        Paint()
          ..color = playerPink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }
    final a = start + playedSweep;
    final thumb = Offset(center.dx + radius * math.cos(a), center.dy + radius * math.sin(a));
    canvas.drawCircle(thumb, 7, Paint()..color = playerPink.withValues(alpha: 0.3));
    canvas.drawCircle(thumb, 4.5, Paint()..color = AppColors.text);
  }

  @override
  bool shouldRepaint(covariant _DomePainter old) => old.fraction != fraction || old.inset != inset;
}
