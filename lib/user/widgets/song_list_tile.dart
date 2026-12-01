import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/song.dart';
import '../../state/app_state.dart';
import 'cover_image.dart';
import 'song_options_sheet.dart';
import '../../theme/app_colors.dart';

class SongListTile extends StatelessWidget {
  final Song song;

  /// The list this tile belongs to; it becomes the play queue on tap.
  final List<Song>? queue;

  /// Set inside a user playlist so the menu can offer "Remove".
  final String? playlistId;

  /// Use the large card player (Trending / playlist songs).
  final bool cardPlayer;

  const SongListTile({super.key, required this.song, this.queue, this.playlistId, this.cardPlayer = false});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isCurrent = state.currentSong?.id == song.id;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      onTap: () => state.playSong(song, queue: queue, cardPlayer: cardPlayer),
      leading: CoverImage(song.coverUrl, width: 48, height: 48, borderRadius: BorderRadius.circular(4)),
      title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: isCurrent ? AppColors.accent : AppColors.text)),
      subtitle: Row(
        children: [
          if (state.isDownloaded(song.id))
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Icon(Icons.download_done, size: 14, color: AppColors.accent),
            ),
          Expanded(child: Text('${song.artist} • ${song.album}', maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(state.isLiked(song.id) ? Icons.favorite : Icons.favorite_border, size: 20, color: state.isLiked(song.id) ? AppColors.hot : AppColors.textMuted),
            onPressed: () => state.toggleLike(song.id),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, size: 20, color: AppColors.textMuted),
            onPressed: () => showSongOptions(context, song, removeFromPlaylistId: playlistId),
          ),
        ],
      ),
    );
  }
}
