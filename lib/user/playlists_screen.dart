import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'playlist_detail_screen.dart';
import 'widgets/cover_image.dart';
import 'widgets/song_options_sheet.dart';
import '../theme/app_colors.dart';

class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({super.key});

  Future<void> _showCreateDialog(BuildContext context) async {
    final state = context.read<AppState>();
    final name = await promptText(context, title: 'New Playlist', hint: 'Playlist name');
    if (name != null && name.isNotEmpty) state.createPlaylist(name);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lists = state.playlists;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Playlists'),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: () => _showCreateDialog(context))],
      ),
      body: lists.isEmpty
          ? Center(
              child: TextButton.icon(
                onPressed: () => _showCreateDialog(context),
                icon: const Icon(Icons.add, color: AppColors.accent),
                label: const Text('Create your first playlist', style: TextStyle(color: AppColors.accent)),
              ),
            )
          : ListView.builder(
              itemCount: lists.length,
              itemBuilder: (ctx, i) {
                final pl = lists[i];
                return ListTile(
                  leading: CoverImage(pl.coverUrl, width: 50, height: 50, borderRadius: BorderRadius.circular(6)),
                  title: Text(pl.title),
                  subtitle: Text('${pl.songs.length} songs'),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlaylistDetailScreen(playlistId: pl.id))),
                );
              },
            ),
    );
  }
}
