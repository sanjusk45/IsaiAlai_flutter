import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/glass.dart';
import 'widgets/cover_image.dart';
import 'widgets/media_card.dart';
import 'widgets/mini_player_widget.dart';
import 'widgets/song_list_tile.dart';

/// A titled list of songs ("See All", Favourites, Downloads, Trending).
/// [songsOf] reads the list from the app state so it stays up to date.
class SongListScreen extends StatelessWidget {
  final String title;
  final List<Song> Function(AppState state) songsOf;
  final String emptyText;
  final bool cardPlayer;

  /// Plays everything here with 8D surround on.
  final bool spatial8d;

  const SongListScreen({
    super.key,
    required this.title,
    required this.songsOf,
    this.emptyText = 'No songs yet.',
    this.cardPlayer = false,
    this.spatial8d = false,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final songs = songsOf(state);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
      extendBodyBehindAppBar: true,
      body: GlowBackground(
        child: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.of(context).padding.top + kToolbarHeight + 8,
                  16,
                  300),
              children: [
                PlayShuffleButtons(
                  onPlay: songs.isEmpty
                      ? null
                      : () => spatial8d
                          ? state.play8d(songs.first, songs)
                          : state.playAll(songs, cardPlayer: cardPlayer),
                  onShuffle: songs.isEmpty
                      ? null
                      : () => spatial8d
                          ? state.play8d(
                              (List.of(songs)..shuffle()).first, songs)
                          : state.playAll(songs,
                              shuffle: true, cardPlayer: cardPlayer),
                ),
                const SizedBox(height: 12),
                if (songs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Center(
                        child: Text(emptyText,
                            style:
                                const TextStyle(color: AppColors.textMuted))),
                  )
                else
                  Glass(
                    radius: 20,
                    tint: AppColors.glassStrong,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: songs
                          .map((s) => spatial8d
                              ? _Tile8d(
                                  song: s, onTap: () => state.play8d(s, songs))
                              : SongListTile(
                                  song: s,
                                  queue: songs,
                                  cardPlayer: cardPlayer))
                          .toList(),
                    ),
                  ),
              ],
            ),
            const Positioned(
                left: 8, right: 8, bottom: 8, child: MiniPlayerWidget()),
          ],
        ),
      ),
    );
  }
}

/// Song row for 8D lists: tap plays it with 8D surround on.
class _Tile8d extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;
  const _Tile8d({required this.song, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CoverImage(song.coverUrl,
          width: 48, height: 48, borderRadius: BorderRadius.circular(10)),
      title: Text(song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(song.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textMuted)),
      trailing: Container(
        padding: const EdgeInsets.fromLTRB(6, 3, 8, 3),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: AppColors.hotGradient),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.surround_sound_rounded,
                size: 13, color: AppColors.onImage),
            SizedBox(width: 3),
            Text('8D',
                style: TextStyle(
                    color: AppColors.onImage,
                    fontSize: 11,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
