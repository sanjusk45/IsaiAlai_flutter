import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/song.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glass.dart';
import '../lyrics_queue_screen.dart';
import 'arc_bars_progress.dart';
import 'cover_image.dart';
import 'mini_player_widget.dart'
    show LyricsLink, PinkPlayButton, TitleWithTimes;
import 'orbit_dot.dart';
import 'song_options_sheet.dart';
import 'spatial_panel.dart';

Future<void> showNowPlaying(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const NowPlayingModal(),
  );
}

String formatDuration(Duration d) {
  final min = d.inMinutes;
  final sec = d.inSeconds % 60;
  return '$min:${sec.toString().padLeft(2, '0')}';
}

/// Full-screen player. Songs started from Trending Now or a playlist use the
/// album-image style; every other song uses the round-cover sound-wave style.
/// Both sit on a light backdrop made from the playing song's cover.
class NowPlayingModal extends StatelessWidget {
  const NowPlayingModal({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final song = state.currentSong;
    if (song == null) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SizedBox(
        height: MediaQuery.of(context).size.height,
        child: Stack(
          children: [
            Positioned.fill(child: _SongBackdrop(song: song)),
            state.cardPlayer
                ? _PicturePlayer(song: song)
                : _WavePlayer(song: song),
          ],
        ),
      ),
    );
  }
}

void _openLyricsQueue(BuildContext context, int tab) {
  Navigator.push(context,
      MaterialPageRoute(builder: (_) => LyricsQueueScreen(initialTab: tab)));
}

/// ••• menu shared by both styles.
void _showPlayerMenu(BuildContext context, Song song) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (ctx) {
      final s = ctx.watch<AppState>();
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.shuffle,
                  color: s.shuffleEnabled ? playerPink : AppColors.text),
              title: Text(s.shuffleEnabled ? 'Shuffle: On' : 'Shuffle: Off'),
              onTap: s.toggleShuffle,
            ),
            if (s.spatial8dAvailable)
              ListTile(
                leading: Icon(Icons.headphones_rounded,
                    color: s.spatial8d ? playerPink : AppColors.text),
                title: Text(s.spatial8d ? '8D Studio: On' : '8D Studio'),
                onTap: () {
                  Navigator.pop(ctx);
                  showSpatialPanel(context);
                },
              ),
            ListTile(
              leading: const Icon(Icons.queue_music),
              title: const Text('Up Next (Queue)'),
              onTap: () {
                Navigator.pop(ctx);
                _openLyricsQueue(context, 1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.lyrics_outlined),
              title: const Text('Lyrics'),
              onTap: () {
                Navigator.pop(ctx);
                _openLyricsQueue(context, 0);
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: const Text('Add to Playlist'),
              onTap: () {
                Navigator.pop(ctx);
                showAddToPlaylistSheet(context, song);
              },
            ),
            ListTile(
              leading: const Icon(Icons.more_horiz),
              title: const Text('More options'),
              onTap: () {
                Navigator.pop(ctx);
                showSongOptions(context, song);
              },
            ),
          ],
        ),
      );
    },
  );
}

Widget _header(BuildContext context, Song song, {bool showAlbum = true}) => Row(
      children: [
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              size: 34, color: AppColors.text),
          onPressed: () => Navigator.pop(context),
        ),
        Expanded(
          child: showAlbum
              ? Text(
                  'PLAYING FROM\n${song.album.toUpperCase()}',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text60,
                      letterSpacing: 0.6),
                )
              : const SizedBox.shrink(),
        ),
        IconButton(
          icon: const Icon(Icons.more_horiz_rounded,
              size: 30, color: AppColors.text),
          onPressed: () => _showPlayerMenu(context, song),
        ),
      ],
    );

/// Light backdrop: the playing song's cover, big, faded and blurred on the
/// right, soft coral / blue glows, and a blue wave along the bottom.
class _SongBackdrop extends StatelessWidget {
  final Song song;
  const _SongBackdrop({required this.song});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, c) {
      return Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF5F7FD), Color(0xFFEAF0FB)],
                ),
              ),
            ),
          ),
          // The song's own artwork, washed out like a poster behind glass.
          Positioned(
            // Wider than the screen on both sides so no image edge shows.
            top: -40,
            left: -c.maxWidth * 0.2,
            right: -c.maxWidth * 0.35,
            height: c.maxHeight * 0.66,
            child: ShaderMask(
              shaderCallback: (r) => const RadialGradient(
                center: Alignment(0.35, -0.2),
                radius: 0.85,
                colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
              ).createShader(r),
              blendMode: BlendMode.dstIn,
              child: Opacity(
                opacity: 0.22,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                  child: CoverImage(song.coverUrl),
                ),
              ),
            ),
          ),
          Positioned(
              top: 40,
              left: -90,
              child: _blob(AppColors.hotSoft.withValues(alpha: 0.35), 240)),
          Positioned(
              top: c.maxHeight * 0.42,
              left: -120,
              child: _blob(AppColors.accentSoft.withValues(alpha: 0.35), 260)),
          Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 140,
              child: CustomPaint(painter: _BottomWavePainter())),
        ],
      );
    });
  }

  static Widget _blob(Color c, double size) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)])),
        ),
      );
}

class _BottomWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    void wave(double lift, double amp, double shift, List<Color> colors) {
      final h = size.height;
      final path = Path()..moveTo(0, h);
      for (double x = 0; x <= size.width; x += 4) {
        path.lineTo(
            x, h * lift + math.sin(x / size.width * math.pi * 2 + shift) * amp);
      }
      path
        ..lineTo(size.width, h)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
                  colors: colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight)
              .createShader(Offset.zero & size),
      );
    }

    wave(0.35, 18, 0.6, [
      AppColors.accentSoft.withValues(alpha: 0.35),
      AppColors.accent.withValues(alpha: 0.45)
    ]);
    wave(0.55, 14, 2.4, [
      AppColors.accent.withValues(alpha: 0.55),
      AppColors.accentDeep.withValues(alpha: 0.75)
    ]);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Glass bar: repeat · previous · big blue play · next · queue.
class _GlassControls extends StatelessWidget {
  final AppState state;
  const _GlassControls({required this.state});

  @override
  Widget build(BuildContext context) {
    final repeatOn = state.repeatMode != PlaybackRepeat.off;
    return SizedBox(
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            left: 0,
            right: 0,
            height: 72,
            child: Glass(
                radius: 36,
                tint: AppColors.glassStrong,
                child: SizedBox.expand()),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                tooltip: 'Repeat',
                iconSize: 28,
                icon: Icon(
                  state.repeatMode == PlaybackRepeat.one
                      ? Icons.repeat_one_rounded
                      : Icons.repeat_rounded,
                  color: repeatOn ? AppColors.accent : AppColors.text,
                ),
                onPressed: state.cycleRepeatMode,
              ),
              IconButton(
                  iconSize: 40,
                  icon: const Icon(Icons.skip_previous_rounded,
                      color: AppColors.text),
                  onPressed: state.previousTrack),
              PinkPlayButton(
                  size: 88,
                  isPlaying: state.isPlaying,
                  onTap: state.togglePlayPause),
              IconButton(
                  iconSize: 40,
                  icon: const Icon(Icons.skip_next_rounded,
                      color: AppColors.text),
                  onPressed: state.nextTrack),
              IconButton(
                tooltip: 'Up next',
                iconSize: 28,
                icon: const Icon(Icons.queue_music_rounded,
                    color: AppColors.text),
                onPressed: () => _openLyricsQueue(context, 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// Style 1: album image + curved bars (Trending / playlist songs)
// ===========================================================================
class _PicturePlayer extends StatelessWidget {
  final Song song;
  const _PicturePlayer({required this.song});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final liked = state.isLiked(song.id);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        children: [
          _header(context, song),
          const Spacer(),
          GestureDetector(
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v < -250) state.nextTrack();
              if (v > 250) state.previousTrack();
            },
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) < -250) _openLyricsQueue(context, 0);
            },
            child: LayoutBuilder(builder: (ctx, c) {
              final size = math.min(c.maxWidth - 12, 320.0);
              final cover = Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.glassStrong,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppColors.glassBorder),
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.18),
                        blurRadius: 30,
                        offset: const Offset(0, 14))
                  ],
                ),
                child: CoverImage(song.coverUrl,
                    width: size,
                    height: size,
                    borderRadius: BorderRadius.circular(24)),
              );
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  cover,
                  OrbitDot(radius: size / 2 + 4, square: true),
                ],
              );
            }),
          ),
          const Spacer(),
          const ArcBarsProgress(height: 78, sag: 24),
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(width: 48),
              Expanded(child: TitleWithTimes(song: song, titleSize: 22)),
              IconButton(
                tooltip: liked ? 'Unlike' : 'Like',
                icon: Icon(
                    liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: AppColors.hot,
                    size: 26),
                onPressed: () => state.toggleLike(song.id),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _GlassControls(state: state),
          const LyricsLink(),
        ],
      ),
    );
  }
}

// ===========================================================================
// Style 2: round cover + progress ring + sound wave (all other songs)
// ===========================================================================
class _WavePlayer extends StatefulWidget {
  final Song song;
  const _WavePlayer({required this.song});

  @override
  State<_WavePlayer> createState() => _WavePlayerState();
}

class _WavePlayerState extends State<_WavePlayer>
    with SingleTickerProviderStateMixin {
  /// Drives the sound-wave motion.
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(seconds: 12));

  /// Fraction (0–1) while the user drags around the ring; null otherwise.
  double? _drag;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _share(Song song) async {
    await Clipboard.setData(ClipboardData(
        text: 'Listening to "${song.title}" by ${song.artist} on IsaiAlai'));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Song details copied to share')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final song = widget.song;

    if (state.isPlaying && !_anim.isAnimating) {
      _anim.repeat();
    } else if (!state.isPlaying && _anim.isAnimating) {
      _anim.stop();
    }

    final totalMs = state.currentDuration.inMilliseconds;
    final played = totalMs > 0
        ? (state.currentPosition.inMilliseconds / totalMs).clamp(0.0, 1.0)
        : 0.0;
    final fraction = _drag ?? played;
    final liked = state.isLiked(song.id);
    final downloaded = state.isDownloaded(song.id);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        children: [
          _header(context, song, showAlbum: false),
          const Spacer(),

          // ---- Round cover with progress ring ----
          LayoutBuilder(builder: (ctx, c) {
            final art = math.min(c.maxWidth * 0.6, 260.0);
            final ring = art + 52;
            final box = Size(c.maxWidth, ring / 2 + art / 2 + 30);
            final center = Offset(box.width / 2, art / 2 + 26);

            double toFraction(Offset p) {
              final a = math.atan2(p.dy - center.dy, p.dx - center.dx);
              if (a < 0) return p.dx < center.dx ? 0 : 1; // upper half
              return ((math.pi - a) / math.pi).clamp(0.0, 1.0);
            }

            void seek(double f) {
              setState(() => _drag = null);
              if (totalMs > 0)
                state.seekTo(Duration(milliseconds: (f * totalMs).round()));
            }

            const timeStyle = TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w600);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) =>
                  setState(() => _drag = toFraction(d.localPosition)),
              onPanEnd: (_) => seek(_drag ?? played),
              onTapUp: (d) {
                if ((d.localPosition - center).distance > art / 2 + 4)
                  seek(toFraction(d.localPosition));
              },
              child: SizedBox.fromSize(
                size: box,
                child: Stack(
                  children: [
                    Positioned.fill(
                        child: CustomPaint(
                            painter: _RingPainter(
                                center: center,
                                radius: ring / 2,
                                fraction: fraction))),
                    Positioned(
                      left: center.dx - art / 2 - 8,
                      top: center.dy - art / 2 - 8,
                      // Cover stays still (no spinning), with a glass rim.
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.glassStrong,
                          border: Border.all(
                              color: AppColors.glassBorder, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.18),
                                blurRadius: 30,
                                offset: const Offset(0, 12))
                          ],
                        ),
                        child: CoverImage(song.coverUrl,
                            width: art, height: art, circle: true),
                      ),
                    ),
                    Positioned(
                      left: center.dx - art / 2 - 6,
                      top: center.dy - art / 2 - 6,
                      child: OrbitDot(radius: art / 2 + 6),
                    ),
                    Positioned(
                      left: math.max(0, center.dx - ring / 2 - 20),
                      top: center.dy - 36,
                      child: Text(
                          formatDuration(Duration(
                              milliseconds: (fraction * totalMs).round())),
                          style: timeStyle),
                    ),
                    Positioned(
                      right:
                          math.max(0, c.maxWidth - (center.dx + ring / 2) - 20),
                      top: center.dy - 36,
                      child: Text(formatDuration(state.currentDuration),
                          style: timeStyle),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 10),

          // ---- Like / Download / Share ----
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _GlassAction(
                icon: liked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                label: liked ? 'Liked' : 'Like',
                onTap: () => state.toggleLike(song.id),
              ),
              const SizedBox(width: 18),
              _GlassAction(
                icon: downloaded
                    ? Icons.download_done_rounded
                    : Icons.download_rounded,
                label: downloaded ? 'Saved' : 'Download',
                onTap: () => state.toggleDownload(song.id),
              ),
              const SizedBox(width: 18),
              _GlassAction(
                  icon: Icons.share_outlined,
                  label: 'Share',
                  onTap: () => _share(song)),
            ],
          ),
          const SizedBox(height: 4),

          // ---- Sound wave ----
          SizedBox(
            height: 76,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _anim,
              builder: (_, __) => CustomPaint(
                  painter: _SoundWavePainter(
                      t: _anim.value, energy: state.isPlaying ? 1.0 : 0.3)),
            ),
          ),
          if (state.spatial8dAvailable) ...[
            const SizedBox(height: 4),
            _SpatialAudioBar(state: state),
          ],
          const SizedBox(height: 14),

          Text(
            song.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.text),
          ),
          const SizedBox(height: 4),
          Text(
            song.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
          ),
          const Spacer(),
          _GlassControls(state: state),
        ],
      ),
    );
  }
}

/// Glass tile with a red icon and a label underneath (Like / Download / Share).
class _GlassAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _GlassAction(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Glass(
            radius: 22,
            tint: AppColors.glassStrong,
            child: SizedBox(
                width: 68,
                height: 50,
                child: Icon(icon, color: AppColors.hot, size: 26)),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  color: AppColors.text70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

/// Lower half-ring progress: light track, red→blue played part, white thumb.
class _RingPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final double fraction;
  _RingPainter(
      {required this.center, required this.radius, required this.fraction});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    const start = math.pi; // left side, running down through the bottom
    const sweep = -math.pi;

    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..color = const Color(0xFFD3DCEC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    final playedSweep = sweep * fraction;
    if (fraction > 0) {
      canvas.drawArc(
        rect,
        start,
        playedSweep,
        false,
        Paint()
          ..shader = const SweepGradient(
            startAngle: 0,
            endAngle: math.pi,
            colors: [AppColors.accent, Color(0xFFB86FD8), AppColors.hot],
          ).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }

    final a = start + playedSweep;
    final thumb = Offset(
        center.dx + radius * math.cos(a), center.dy + radius * math.sin(a));
    canvas.drawCircle(
        thumb, 14, Paint()..color = AppColors.hot.withValues(alpha: 0.18));
    canvas.drawCircle(thumb, 10, Paint()..color = AppColors.surface);
    canvas.drawCircle(
      thumb,
      10,
      Paint()
        ..color = AppColors.hot
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.fraction != fraction || old.center != center || old.radius != radius;
}

/// Red equalizer bars inside swelling sine ribbons, drifting while playing.
/// [energy] calms the motion when paused.
class _SoundWavePainter extends CustomPainter {
  final double t;
  final double energy;
  _SoundWavePainter({required this.t, required this.energy});

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final phase = t * math.pi * 2 * 6;

    double envelope(double x) {
      final u = x / size.width;
      double e = 0.06;
      for (var i = 0; i < 3; i++) {
        final c = (0.22 + 0.28 * i + 0.1 * math.sin(phase / 6 + i * 2)) % 1.0;
        final d = u - c;
        e += math.exp(-d * d / 0.010) * (0.75 + 0.25 * math.sin(phase / 3 + i));
      }
      return e.clamp(0.0, 1.0);
    }

    // Vertical bars.
    final bar = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6;
    for (double x = 6; x < size.width - 4; x += 7) {
      final env = envelope(x);
      final h = (0.12 + env * (0.75 + 0.25 * math.sin(x * 0.35 + phase))) *
          midY *
          energy;
      bar.color = AppColors.hot.withValues(alpha: 0.35 + 0.55 * env);
      canvas.drawLine(Offset(x, midY - h), Offset(x, midY + h), bar);
    }

    // Crossing ribbons on top.
    const ribbons = [(AppColors.hot, 1.0, 0.0), (AppColors.hotSoft, 1.35, 1.7)];
    for (final (color, freq, offset) in ribbons) {
      for (final sign in const [1.0, -1.0]) {
        final path = Path();
        for (double x = 0; x <= size.width; x += 2) {
          final y = midY +
              sign *
                  math.sin(x / size.width * math.pi * 2 * 3 * freq +
                      phase * 0.5 +
                      offset) *
                  envelope(x) *
                  midY *
                  0.9 *
                  energy;
          if (x == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }
    // Hairline through the middle.
    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()
        ..color = AppColors.hot.withValues(alpha: 0.5)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _SoundWavePainter old) =>
      old.t != t || old.energy != energy;
}

/// "8D Surround" pill (red when on) + glass orbit-speed chips
/// (Slow 12 s / Normal 8 s / Fast 4 s).
class _SpatialAudioBar extends StatelessWidget {
  final AppState state;
  const _SpatialAudioBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final on = state.spatial8d;
    // One row; shrinks a little on narrow phones instead of wrapping.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          GestureDetector(
            onTap: state.toggle8d,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.fromLTRB(8, 7, 16, 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: on
                    ? const LinearGradient(
                        colors: [AppColors.hot, Color(0xFFFF4D5E)])
                    : null,
                color: on ? null : AppColors.glassStrong,
                border: Border.all(
                    color: on ? Colors.transparent : AppColors.glassBorder),
                boxShadow: on
                    ? [
                        BoxShadow(
                            color: AppColors.hot.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6))
                      ]
                    : [
                        BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.08),
                            blurRadius: 12)
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: on ? AppColors.onImage : AppColors.hot),
                    child: Text(
                      '8D',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: on ? AppColors.hot : AppColors.onImage),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    on ? '8D Surround On' : '8D Audio',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: on ? AppColors.onImage : AppColors.text),
                  ),
                ],
              ),
            ),
          ),
          if (on)
            for (final e in AppState.orbitSpeeds.entries)
              GestureDetector(
                onTap: () => state.setOrbitSpeed(e.key),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: state.orbitSpeed == e.key
                        ? AppColors.accent.withValues(alpha: 0.12)
                        : AppColors.glassStrong,
                    border: Border.all(
                        color: state.orbitSpeed == e.key
                            ? AppColors.accent
                            : AppColors.glassBorder),
                  ),
                  child: Text(
                    '${e.key[0].toUpperCase()}${e.key.substring(1)} ${e.value}s',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: state.orbitSpeed == e.key
                          ? AppColors.accent
                          : AppColors.text,
                    ),
                  ),
                ),
              ),
          IconButton(
            tooltip: '8D Studio',
            style: IconButton.styleFrom(
                backgroundColor: AppColors.glassStrong,
                side: const BorderSide(color: AppColors.glassBorder)),
            icon:
                const Icon(Icons.tune_rounded, size: 20, color: AppColors.text),
            onPressed: () => showSpatialPanel(context),
          ),
        ],
      ),
    );
  }
}
