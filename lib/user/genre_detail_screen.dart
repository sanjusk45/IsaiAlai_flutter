import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/genre.dart';
import '../models/song.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/glass.dart';
import 'widgets/media_card.dart';
import 'widgets/mini_player_widget.dart';
import 'widgets/song_list_tile.dart';

/// Songs for a genre or mood. When the catalog has none tagged (live
/// JioSaavn songs are only tagged "Tamil"), it searches JioSaavn for the
/// genre name instead, e.g. "Anirudh Hits" or "Tamil Kuthu".
class GenreDetailScreen extends StatefulWidget {
  final String genreId;
  const GenreDetailScreen({super.key, required this.genreId});

  @override
  State<GenreDetailScreen> createState() => _GenreDetailScreenState();
}

class _GenreDetailScreenState extends State<GenreDetailScreen> {
  List<Song>? _found;
  bool _searching = false;

  Future<void> _searchFor(Genre genre) async {
    if (_searching || _found != null) return;
    _searching = true;
    try {
      final q = genre.name.toLowerCase().contains('tamil') ? genre.name : '${genre.name} Tamil';
      final r = await context.read<AppState>().searchRemote(q);
      if (mounted) setState(() => _found = r.songs);
    } catch (_) {
      if (mounted) setState(() => _found = const []);
    } finally {
      _searching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final matches = state.genres.where((g) => g.id == widget.genreId);
    if (matches.isEmpty) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('This category is no longer available.')));
    }
    final genre = matches.first;
    final local = state.songsForGenre(genre);
    if (local.isEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _searchFor(genre));
    final songs = local.isNotEmpty ? local : (_found ?? const <Song>[]);
    final loading = local.isEmpty && _found == null;
    final color = Color(genre.colorValue);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlowBackground(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 150,
                  backgroundColor: color,
                  foregroundColor: AppColors.onImage,
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(genre.name, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.onImage)),
                    background: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [color, Color.lerp(color, AppColors.accentDeep, 0.45)!],
                        ),
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 300),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Text(
                        loading ? 'Finding songs...' : '${genre.isMood ? 'Mood' : 'Genre'} • ${songs.length} songs',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 12),
                      PlayShuffleButtons(
                        onPlay: songs.isEmpty ? null : () => state.playAll(songs),
                        onShuffle: songs.isEmpty ? null : () => state.playAll(songs, shuffle: true),
                      ),
                      const SizedBox(height: 12),
                      if (loading)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
                        )
                      else if (songs.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: Text('No songs in this category yet.', style: TextStyle(color: AppColors.textMuted))),
                        )
                      else
                        Glass(
                          radius: 20,
                          tint: AppColors.glassStrong,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(children: songs.map((s) => SongListTile(song: s, queue: songs)).toList()),
                        ),
                    ]),
                  ),
                ),
              ],
            ),
            const Positioned(left: 8, right: 8, bottom: 8, child: MiniPlayerWidget()),
          ],
        ),
      ),
    );
  }
}
