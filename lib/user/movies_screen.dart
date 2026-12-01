import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/movie.dart';
import '../state/app_state.dart';
import 'movie_detail_screen.dart';
import 'widgets/cover_image.dart';
import 'widgets/mini_player_widget.dart';
import '../theme/app_colors.dart';

/// Tamil movies with search; tap one for its cast and songs.
class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  List<Movie> _movies = [];
  bool _loading = true;
  String? _error;
  Timer? _debounce;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final movies = await context.read<AppState>().loadMovies(query: _query);
      if (mounted) setState(() => _movies = movies);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load movies.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch(String value) {
    _query = value.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final columns = width > 900 ? 5 : (width > 600 ? 4 : 2);

    return Scaffold(
      appBar: AppBar(title: const Text('Tamil Movies')),
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.accent,
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 300),
              children: [
                TextField(
                  onChanged: _onSearch,
                  style: const TextStyle(color: Colors.black87),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.surface,
                    hintText: 'Movie, director, music director...',
                    hintStyle: const TextStyle(color: AppColors.textMuted),
                    prefixIcon: const Icon(Icons.search, color: Colors.black87),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                if (_loading && _movies.isEmpty)
                  const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator(color: AppColors.accent)))
                else if (_error != null)
                  Center(child: Column(children: [
                    Text(_error!, style: const TextStyle(color: AppColors.textMuted)),
                    TextButton(onPressed: _load, child: const Text('Retry')),
                  ]))
                else if (_movies.isEmpty)
                  const Padding(padding: EdgeInsets.all(48), child: Center(child: Text('No movies found.', style: TextStyle(color: AppColors.textMuted))))
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.62,
                    ),
                    itemCount: _movies.length,
                    itemBuilder: (ctx, i) => MovieCard(movie: _movies[i]),
                  ),
              ],
            ),
          ),
          const Positioned(left: 8, right: 8, bottom: 8, child: MiniPlayerWidget()),
        ],
      ),
    );
  }
}

class MovieCard extends StatelessWidget {
  final Movie movie;
  final double? width;
  const MovieCard({super.key, required this.movie, this.width});

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (movie.releaseYear != null) '${movie.releaseYear}',
      if (movie.heroes.isNotEmpty) movie.heroes.join(', ') else if (movie.musicDirectorName.isNotEmpty) movie.musicDirectorName,
    ].join(' • ');
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MovieDetailScreen(movieId: movie.id))),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CoverImage(movie.posterUrl, borderRadius: BorderRadius.circular(10), placeholderIcon: Icons.movie),
                  ),
                  if (movie.status == 'upcoming')
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)),
                        child: const Text('UPCOMING', style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(movie.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
