import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'artist_detail_screen.dart';
import 'widgets/cover_image.dart';
import 'widgets/media_card.dart';
import 'widgets/mini_player_widget.dart';
import 'widgets/song_list_tile.dart';
import '../theme/app_colors.dart';

class AlbumDetailScreen extends StatefulWidget {
  /// Our album id (al_...) or a JioSaavn album id (saavn_...).
  final String albumId;
  const AlbumDetailScreen({super.key, required this.albumId});

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  AlbumPage? _page;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final page = await context.read<AppState>().loadAlbumPage(widget.albumId);
      if (mounted) setState(() => _page = page);
    } catch (e) {
      debugPrint('Album page failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final album = _page?.album ?? state.albumById(widget.albumId);
    if (album == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: _loading ? const CircularProgressIndicator(color: AppColors.accent) : const Text('Album not found.'),
        ),
      );
    }
    final songs = _page?.songs ?? state.songsByAlbum(album);
    final total = songs.fold<Duration>(Duration.zero, (sum, s) => sum + s.duration);
    final artist = songs.isNotEmpty ? state.artistForSong(songs.first) : null;

    return Scaffold(
      appBar: AppBar(),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 300),
            children: [
              Center(child: CoverImage(album.coverUrl, width: 220, height: 220, borderRadius: BorderRadius.circular(8))),
              const SizedBox(height: 16),
              Text(album.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: artist == null
                    ? null
                    : () => Navigator.push(context, MaterialPageRoute(builder: (_) => ArtistDetailScreen(artistId: artist.id))),
                child: Text(album.artist, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 4),
              Text(
                'Album • ${album.releaseYear} • ${songs.length} songs, ${total.inMinutes} min'
                '${album.label.isNotEmpty ? '\n© ${album.releaseYear} ${album.label}' : ''}',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              PlayShuffleButtons(
                onPlay: songs.isEmpty ? null : () => state.playAll(songs),
                onShuffle: songs.isEmpty ? null : () => state.playAll(songs, shuffle: true),
              ),
              const SizedBox(height: 8),
              if (songs.isEmpty && _loading)
                const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: AppColors.accent))),
              if (songs.isEmpty && !_loading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('No tracks on this album yet.', style: TextStyle(color: AppColors.textMuted))),
                ),
              ...songs.map((s) => SongListTile(song: s, queue: songs)),
            ],
          ),
          const Positioned(left: 8, right: 8, bottom: 8, child: MiniPlayerWidget()),
        ],
      ),
    );
  }
}
