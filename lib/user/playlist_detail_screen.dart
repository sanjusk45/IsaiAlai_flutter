import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'widgets/cover_image.dart';
import 'widgets/cover_picker_sheet.dart';
import 'widgets/media_card.dart';
import 'widgets/mini_player_widget.dart';
import 'widgets/song_list_tile.dart';
import 'widgets/song_options_sheet.dart';
import '../theme/app_colors.dart';

/// Shows any playlist. The user's own playlists can be renamed, given a new
/// cover, have tracks removed, or be deleted; official ones are read-only.
class PlaylistDetailScreen extends StatelessWidget {
  final String playlistId;
  const PlaylistDetailScreen({super.key, required this.playlistId});

  Future<void> _rename(BuildContext context, AppState state, String current) async {
    final name = await promptText(context, title: 'Rename Playlist', initial: current);
    if (name != null && name.isNotEmpty) state.renamePlaylist(playlistId, name);
  }

  Future<void> _changeCover(BuildContext context, AppState state, List<String> songCovers) async {
    final choices = {...songCovers, ...state.albums.map((a) => a.coverUrl)}.toList();
    final url = await showCoverPicker(context, choices: choices);
    if (url != null) state.setPlaylistCover(playlistId, url);
  }

  Future<void> _delete(BuildContext context, AppState state, String title) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete playlist?'),
        content: Text('"$title" will be removed from your library.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Color(0xFFE53935)))),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      Navigator.pop(context);
      state.deletePlaylist(playlistId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final playlist = state.playlistById(playlistId);
    if (playlist == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Playlist not found.')));
    }
    final editable = state.isUserPlaylist(playlistId);
    final songs = playlist.songs;

    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.title),
        actions: [
          if (editable)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'rename') _rename(context, state, playlist.title);
                if (v == 'cover') _changeCover(context, state, songs.map((s) => s.coverUrl).toList());
                if (v == 'delete') _delete(context, state, playlist.title);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'rename', child: ListTile(leading: Icon(Icons.edit), title: Text('Rename'))),
                PopupMenuItem(value: 'cover', child: ListTile(leading: Icon(Icons.image_outlined), title: Text('Change Cover'))),
                PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline, color: Color(0xFFE53935)), title: Text('Delete Playlist'))),
              ],
            ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 300),
            children: [
              Center(
                child: GestureDetector(
                  onTap: editable ? () => _changeCover(context, state, songs.map((s) => s.coverUrl).toList()) : null,
                  child: Stack(
                    children: [
                      CoverImage(playlist.coverUrl, width: 200, height: 200, borderRadius: BorderRadius.circular(8)),
                      if (editable)
                        const Positioned(
                          right: 8,
                          bottom: 8,
                          child: CircleAvatar(radius: 16, backgroundColor: Colors.black54, child: Icon(Icons.edit, size: 16, color: AppColors.text)),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (playlist.description.isNotEmpty)
                Text(playlist.description, style: const TextStyle(color: AppColors.textMuted)),
              Text('${songs.length} songs', style: const TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 16),
              PlayShuffleButtons(
                onPlay: songs.isEmpty ? null : () => state.playAll(songs, cardPlayer: true),
                onShuffle: songs.isEmpty ? null : () => state.playAll(songs, shuffle: true, cardPlayer: true),
              ),
              const SizedBox(height: 8),
              if (songs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text('No songs yet. Use "Add to Playlist" from any song\'s menu.',
                        textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
                  ),
                ),
              ...songs.map((song) {
                final tile = SongListTile(song: song, queue: songs, playlistId: editable ? playlistId : null, cardPlayer: true);
                if (!editable) return tile;
                return Dismissible(
                  key: ValueKey('pl_${song.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Color(0xFFE53935),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.remove_circle_outline),
                  ),
                  onDismissed: (_) => state.removeSongFromPlaylist(playlistId, song.id),
                  child: tile,
                );
              }),
            ],
          ),
          const Positioned(left: 8, right: 8, bottom: 8, child: MiniPlayerWidget()),
        ],
      ),
    );
  }
}
