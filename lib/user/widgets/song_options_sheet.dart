import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/song.dart';
import '../../state/app_state.dart';
import '../album_detail_screen.dart';
import '../artist_detail_screen.dart';
import 'cover_image.dart';
import '../../theme/app_colors.dart';

const _green = AppColors.accent;

/// Bottom sheet for picking one of the user's playlists (or creating one).
Future<void> showAddToPlaylistSheet(BuildContext context, Song song) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (ctx) {
      final state = ctx.watch<AppState>();
      final lists = state.playlists;
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Add to Playlist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline, color: _green),
              title: const Text('New Playlist'),
              onTap: () async {
                final name = await promptText(ctx, title: 'New Playlist', hint: 'Playlist name');
                if (name == null || name.isEmpty || !ctx.mounted) return;
                state.createPlaylist(name, coverUrl: song.coverUrl);
                state.addSongToPlaylist(state.playlists.last.id, song);
                Navigator.pop(ctx);
                _snack(context, 'Added to "$name"');
              },
            ),
            ...lists.map((p) => ListTile(
                  leading: CoverImage(p.coverUrl, width: 44, height: 44, borderRadius: BorderRadius.circular(4)),
                  title: Text(p.title),
                  subtitle: Text('${p.songs.length} songs'),
                  onTap: () {
                    final added = state.addSongToPlaylist(p.id, song);
                    Navigator.pop(ctx);
                    _snack(context, added ? 'Added to "${p.title}"' : 'Already in "${p.title}"');
                  },
                )),
          ],
        ),
      );
    },
  );
}

void _snack(BuildContext context, String msg) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: _green, content: Text(msg)));
}

/// Simple one-field text dialog. Returns null on cancel.
Future<String?> promptText(BuildContext context, {required String title, String hint = '', String initial = ''}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Save')),
      ],
    ),
  ).whenComplete(controller.dispose);
}

Future<void> showReportSheet(BuildContext context, Song song) async {
  final state = context.read<AppState>();
  String type = AppState.reportTypes.first;
  final msg = TextEditingController();
  final sent = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text('Report "${song.title}"'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: type,
              items: AppState.reportTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => setLocal(() => type = v ?? type),
              decoration: const InputDecoration(labelText: 'Problem'),
            ),
            const SizedBox(height: 12),
            TextField(controller: msg, maxLines: 3, decoration: const InputDecoration(labelText: 'Details (optional)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send Report')),
        ],
      ),
    ),
  );
  if (sent == true) {
    await state.reportSong(song, type, msg.text.trim());
    if (context.mounted) _snack(context, 'Thanks! Our team will review it.');
  }
  msg.dispose();
}

/// "More" menu for a song: queue, playlist, download, artist, album, report.
Future<void> showSongOptions(BuildContext context, Song song, {String? removeFromPlaylistId}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (ctx) {
      final state = ctx.watch<AppState>();
      final artist = state.artistForSong(song);
      final album = state.albumForSong(song);
      final downloaded = state.isDownloaded(song.id);
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: CoverImage(song.coverUrl, width: 48, height: 48, borderRadius: BorderRadius.circular(4)),
                title: Text(song.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const Divider(color: AppColors.text12),
              ListTile(
                leading: Icon(state.isLiked(song.id) ? Icons.favorite : Icons.favorite_border,
                    color: state.isLiked(song.id) ? _green : AppColors.text),
                title: Text(state.isLiked(song.id) ? 'Remove from Liked Songs' : 'Like'),
                onTap: () => state.toggleLike(song.id),
              ),
              ListTile(
                leading: const Icon(Icons.queue_music),
                title: const Text('Play Next'),
                onTap: () {
                  state.playNext(song);
                  Navigator.pop(ctx);
                  _snack(context, 'Playing next');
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
              if (removeFromPlaylistId != null)
                ListTile(
                  leading: const Icon(Icons.remove_circle_outline),
                  title: const Text('Remove from this Playlist'),
                  onTap: () {
                    state.removeSongFromPlaylist(removeFromPlaylistId, song.id);
                    Navigator.pop(ctx);
                  },
                ),
              ListTile(
                leading: Icon(downloaded ? Icons.download_done : Icons.download_outlined, color: downloaded ? _green : AppColors.text),
                title: Text(downloaded ? 'Remove Download' : 'Download'),
                onTap: () {
                  state.toggleDownload(song.id);
                  Navigator.pop(ctx);
                  _snack(context, downloaded ? 'Removed from downloads' : 'Saved for offline listening');
                },
              ),
              if (artist != null)
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Go to Artist'),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ArtistDetailScreen(artistId: artist.id)));
                  },
                ),
              if (album != null)
                ListTile(
                  leading: const Icon(Icons.album_outlined),
                  title: const Text('Go to Album'),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => AlbumDetailScreen(albumId: album.id)));
                  },
                ),
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Report a Problem'),
                onTap: () {
                  Navigator.pop(ctx);
                  showReportSheet(context, song);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
