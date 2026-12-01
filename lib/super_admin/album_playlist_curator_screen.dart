import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/album.dart';
import '../models/playlist.dart';
import '../models/song.dart';
import '../state/app_state.dart';
import '../user/widgets/cover_image.dart';
import '../user/widgets/cover_picker_sheet.dart';
import 'admin_widgets.dart';
import '../theme/app_colors.dart';

/// Official albums + official playlists, with pin/unpin to the Home screen.
class AlbumPlaylistCuratorScreen extends StatelessWidget {
  const AlbumPlaylistCuratorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return AdminPage(
      title: 'Album & Playlist Curator',
      onRefresh: state.loadCatalog,
      actions: [
        AdminActionButton(label: 'New Album', icon: Icons.album, onPressed: () => _editAlbum(context, null)),
        AdminActionButton(label: 'New Playlist', icon: Icons.playlist_add, onPressed: () => _editPlaylist(context, null)),
      ],
      children: [
        const Text('Featured Playlists', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const Text('Pinned playlists appear on the user Home screen.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 8),
        ...state.officialPlaylists.map((p) => Card(
              color: adminCardColor,
              child: ListTile(
                leading: CoverImage(p.coverUrl, width: 45, height: 45, borderRadius: BorderRadius.circular(4)),
                title: Text(p.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${p.songs.length} songs${p.isFeatured ? ' • Featured' : ''}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: p.isFeatured ? 'Unpin from Home' : 'Pin to Home',
                      icon: Icon(p.isFeatured ? Icons.push_pin : Icons.push_pin_outlined, color: p.isFeatured ? adminGreen : AppColors.textMuted),
                      onPressed: () => state.setPlaylistFeatured(p.id, !p.isFeatured),
                    ),
                    IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editPlaylist(context, p)),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: Color(0xFFE53935)),
                      onPressed: () async {
                        if (await confirmDelete(context, 'playlist "${p.title}"')) state.deleteOfficialPlaylist(p.id);
                      },
                    ),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 24),
        Text('Official Albums (${state.albums.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...state.albums.map((a) => Card(
              color: adminCardColor,
              child: ListTile(
                leading: CoverImage(a.coverUrl, width: 45, height: 45, borderRadius: BorderRadius.circular(4)),
                title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${a.artist} • ${a.releaseYear} • ${state.songsByAlbum(a).length} tracks'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editAlbum(context, a)),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: Color(0xFFE53935)),
                      onPressed: () async {
                        if (await confirmDelete(context, 'album "${a.title}"')) state.deleteAlbum(a.id);
                      },
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Future<void> _editAlbum(BuildContext context, Album? album) async {
    final state = context.read<AppState>();
    final title = TextEditingController(text: album?.title ?? '');
    final artist = TextEditingController(text: album?.artist ?? '');
    final year = TextEditingController(text: '${album?.releaseYear ?? DateTime.now().year}');
    final label = TextEditingController(text: album?.label ?? '');
    var cover = album?.coverUrl ?? (state.allSongs.isNotEmpty ? state.allSongs.first.coverUrl : '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(album == null ? 'New Album' : 'Edit Album'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () async {
                      final url = await showCoverPicker(ctx, choices: state.allSongs.map((s) => s.coverUrl).toSet().toList());
                      if (url != null) setLocal(() => cover = url);
                    },
                    child: CoverImage(cover, width: 100, height: 100, borderRadius: BorderRadius.circular(8)),
                  ),
                  const Text('Tap to change cover', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Album title'), validator: _required),
                  TextFormField(controller: artist, decoration: const InputDecoration(labelText: 'Artist'), validator: _required),
                  TextFormField(
                    controller: year,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Release year'),
                    validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1900 ? 'Enter a valid year' : null,
                  ),
                  TextFormField(controller: label, decoration: const InputDecoration(labelText: 'Record label (optional)')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => formKey.currentState!.validate() ? Navigator.pop(ctx, true) : null, child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved == true) {
      await state.saveAlbum(Album(
        id: album?.id ?? 'al${DateTime.now().millisecondsSinceEpoch}',
        title: title.text.trim(),
        artist: artist.text.trim(),
        coverUrl: cover,
        releaseYear: int.parse(year.text.trim()),
        label: label.text.trim(),
      ));
      if (context.mounted) adminSnack(context, 'Album saved');
    }
  }

  Future<void> _editPlaylist(BuildContext context, Playlist? playlist) async {
    final state = context.read<AppState>();
    final title = TextEditingController(text: playlist?.title ?? '');
    final desc = TextEditingController(text: playlist?.description ?? '');
    var cover = playlist?.coverUrl ?? (state.allSongs.isNotEmpty ? state.allSongs.first.coverUrl : '');
    final selected = <String>{...?playlist?.songs.map((s) => s.id)};
    var featured = playlist?.isFeatured ?? false;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(playlist == null ? 'New Official Playlist' : 'Edit Playlist'),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: () async {
                        final url = await showCoverPicker(ctx, choices: state.allSongs.map((s) => s.coverUrl).toSet().toList());
                        if (url != null) setLocal(() => cover = url);
                      },
                      child: CoverImage(cover, width: 100, height: 100, borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Title'), validator: _required),
                  TextFormField(controller: desc, decoration: const InputDecoration(labelText: 'Description')),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Featured on Home'),
                    value: featured,
                    onChanged: (v) => setLocal(() => featured = v),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 8, bottom: 4),
                    child: Text('Tracks', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  ...state.allSongs.map((s) => CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: selected.contains(s.id),
                        title: Text(s.title),
                        subtitle: Text(s.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
                        onChanged: (v) => setLocal(() => v == true ? selected.add(s.id) : selected.remove(s.id)),
                      )),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => formKey.currentState!.validate() ? Navigator.pop(ctx, true) : null, child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved == true) {
      final songs = state.allSongs.where((s) => selected.contains(s.id)).toList().cast<Song>();
      await state.saveOfficialPlaylist(Playlist(
        id: playlist?.id ?? 'op${DateTime.now().millisecondsSinceEpoch}',
        title: title.text.trim(),
        description: desc.text.trim(),
        coverUrl: cover,
        songs: songs,
        isOfficial: true,
        isFeatured: featured,
      ));
      if (context.mounted) adminSnack(context, 'Playlist saved');
    }
  }

  static String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
}
