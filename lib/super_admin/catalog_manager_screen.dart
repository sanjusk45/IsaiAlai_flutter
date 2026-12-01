import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../user/widgets/cover_image.dart';
import 'admin_widgets.dart';
import 'upload_song_screen.dart';
import '../theme/app_colors.dart';

class CatalogManagerScreen extends StatefulWidget {
  const CatalogManagerScreen({super.key});

  @override
  State<CatalogManagerScreen> createState() => _CatalogManagerScreenState();
}

class _CatalogManagerScreenState extends State<CatalogManagerScreen> {
  String _query = '';
  String _genre = 'All';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final genreNames = ['All', ...state.genres.where((g) => !g.isMood).map((g) => g.name)];
    if (!genreNames.contains(_genre)) _genre = 'All';
    final q = _query.toLowerCase();
    final songs = state.allSongs.where((s) {
      final matchQ = q.isEmpty || s.title.toLowerCase().contains(q) || s.artist.toLowerCase().contains(q) || s.album.toLowerCase().contains(q);
      final matchG = _genre == 'All' || s.genre == _genre;
      return matchQ && matchG;
    }).toList();

    return AdminPage(
      title: 'Live Catalog (${state.allSongs.length} Tracks)',
      onRefresh: state.loadCatalog,
      actions: [
        AdminActionButton(
          label: 'Upload New Track',
          icon: Icons.upload,
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UploadSongScreen())),
        ),
      ],
      children: [
        Row(
          children: [
            Expanded(child: AdminSearchField(hint: 'Search title, artist, album', onChanged: (v) => setState(() => _query = v))),
            const SizedBox(width: 12),
            DropdownButton<String>(
              value: _genre,
              dropdownColor: adminCardColor,
              items: genreNames.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
              onChanged: (v) => setState(() => _genre = v ?? 'All'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (songs.isEmpty)
          const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No tracks match.', style: TextStyle(color: AppColors.textMuted)))),
        ...songs.map((song) {
          return Card(
            color: adminCardColor,
            child: ListTile(
              leading: CoverImage(song.coverUrl, width: 45, height: 45, borderRadius: BorderRadius.circular(4)),
              title: Text(song.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${song.artist} • ${song.album} • ${song.genre}\n${song.playCount} streams',
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              isThreeLine: true,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UploadSongScreen(existing: song))),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: Icon(Icons.delete_outline, color: Color(0xFFE53935)),
                    onPressed: () async {
                      if (!await confirmDelete(context, '"${song.title}"')) return;
                      await state.deleteTrack(song.id);
                      if (context.mounted) adminSnack(context, 'Deleted "${song.title}"');
                    },
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
