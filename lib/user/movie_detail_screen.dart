import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/movie.dart';
import '../state/app_state.dart';
import 'artist_detail_screen.dart';
import 'widgets/cover_image.dart';
import 'widgets/media_card.dart';
import 'widgets/mini_player_widget.dart';
import 'widgets/song_list_tile.dart';
import '../theme/app_colors.dart';

/// Movie page: poster, details, cast & crew and the soundtrack.
class MovieDetailScreen extends StatefulWidget {
  final String movieId;
  const MovieDetailScreen({super.key, required this.movieId});

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  MovieDetail? _detail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await context.read<AppState>().loadMovie(widget.movieId);
      if (mounted) setState(() => _detail = d);
    } catch (e) {
      debugPrint('Movie failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final d = _detail;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: _loading ? const CircularProgressIndicator(color: AppColors.accent) : const Text('Movie not found.'),
        ),
      );
    }
    final m = d.movie;
    final songs = d.songs;
    final facts = [
      if (m.releaseYear != null) '${m.releaseYear}',
      if (m.genre.isNotEmpty) m.genre,
      if (m.runtimeMinutes != null) '${m.runtimeMinutes! ~/ 60}h ${m.runtimeMinutes! % 60}m',
      if (m.status == 'upcoming') 'Upcoming',
    ].join(' • ');

    return Scaffold(
      appBar: AppBar(title: Text(m.title)),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 300),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CoverImage(m.posterUrl, width: 130, height: 190, borderRadius: BorderRadius.circular(10), placeholderIcon: Icons.movie),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        if (facts.isNotEmpty) Text(facts, style: const TextStyle(color: AppColors.textMuted)),
                        const SizedBox(height: 10),
                        if (m.heroes.isNotEmpty) _fact('Starring', m.heroes.join(', ')),
                        if (m.directorName.isNotEmpty) _fact('Director', m.directorName),
                        if (m.musicDirectorName.isNotEmpty) _fact('Music', m.musicDirectorName),
                        if (m.productionHouse.isNotEmpty) _fact('Studio', m.productionHouse),
                      ],
                    ),
                  ),
                ],
              ),
              if (m.synopsis.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(m.synopsis, style: const TextStyle(color: AppColors.text70, height: 1.4)),
              ],
              if (d.cast.isNotEmpty) ...[
                const SectionTitle('Cast & Crew'),
                MediaRow(
                  height: 170,
                  itemCount: d.cast.length,
                  itemBuilder: (ctx, i) {
                    final c = d.cast[i];
                    return MediaCard(
                      imageUrl: c.photoUrl,
                      title: c.name,
                      subtitle: c.characterName.isNotEmpty ? '${c.roleLabel} • ${c.characterName}' : c.roleLabel,
                      circle: true,
                      size: 110,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ArtistDetailScreen(artistId: c.artistId))),
                    );
                  },
                ),
              ],
              const SectionTitle('Songs'),
              PlayShuffleButtons(
                onPlay: songs.isEmpty ? null : () => state.playAll(songs, cardPlayer: true),
                onShuffle: songs.isEmpty ? null : () => state.playAll(songs, shuffle: true, cardPlayer: true),
              ),
              const SizedBox(height: 8),
              if (songs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No songs yet.', style: TextStyle(color: AppColors.textMuted))),
                ),
              ...songs.map((s) => SongListTile(song: s, queue: songs, cardPlayer: true)),
            ],
          ),
          const Positioned(left: 8, right: 8, bottom: 8, child: MiniPlayerWidget()),
        ],
      ),
    );
  }

  Widget _fact(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 13),
            children: [
              TextSpan(text: '$label: ', style: const TextStyle(color: AppColors.textMuted)),
              TextSpan(text: value, style: const TextStyle(color: AppColors.text)),
            ],
          ),
        ),
      );
}
