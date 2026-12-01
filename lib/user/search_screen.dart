import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/genre.dart';
import '../models/song.dart';
import '../state/app_state.dart';
import 'album_detail_screen.dart';
import 'artist_detail_screen.dart';
import 'genre_detail_screen.dart';
import 'widgets/cover_image.dart';
import 'widgets/media_card.dart';
import 'widgets/song_list_tile.dart';
import '../theme/app_colors.dart';
import '../widgets/glass.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  // Server search (JioSaavn + uploads), half a second after typing stops.
  Timer? _debounce;
  SearchResults? _remote;
  String _remoteQuery = '';
  bool _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      setState(() {
        _remote = null;
        _searching = false;
      });
      return;
    }
    _debounce =
        Timer(const Duration(milliseconds: 500), () => _searchServer(q));
  }

  Future<void> _searchServer(String q) async {
    setState(() => _searching = true);
    try {
      final r = await context.read<AppState>().searchRemote(q);
      if (!mounted || _query.trim() != q) return;
      setState(() {
        _remote = r;
        _remoteQuery = q;
      });
    } catch (e) {
      debugPrint('Search failed: $e');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  /// Local matches first, then server results not already shown.
  SearchResults _merged(SearchResults local) {
    final r = _remote;
    if (r == null || _remoteQuery != _query.trim()) return local;
    final songIds = {for (final s in local.songs) s.id};
    final artistIds = {for (final a in local.artists) a.id};
    final albumIds = {for (final a in local.albums) a.id};
    return SearchResults(
      [...local.songs, ...r.songs.where((s) => songIds.add(s.id))],
      [...local.artists, ...r.artists.where((a) => artistIds.add(a.id))],
      [...local.albums, ...r.albums.where((a) => albumIds.add(a.id))],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final results = _merged(state.search(_query));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
          title: const Text('Search Tamil Songs',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      body: GlowBackground(
          child: ListView(
        padding: const EdgeInsets.only(bottom: 300, left: 16, right: 16),
        children: [
          TextField(
            controller: _controller,
            onChanged: _onChanged,
            style: const TextStyle(color: Colors.black87),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              hintText: 'Songs, artists, albums...',
              hintStyle: const TextStyle(color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.search, color: Colors.black87),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, color: Colors.black54),
                      onPressed: () {
                        _controller.clear();
                        _onChanged('');
                      },
                    ),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none),
            ),
          ),
          if (_searching)
            const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.accent,
                backgroundColor: Colors.transparent),
          const SizedBox(height: 16),
          if (_query.trim().isEmpty)
            ..._browse(context, state)
          else
            ..._results(context, state, results),
        ],
      )),
    );
  }

  // Words in genre names that don't point to an artist ("Anirudh Hits" -> "anirudh").
  static const _genericWords = {
    'hits',
    'vibes',
    'classics',
    'melodies',
    'songs',
    'tamil',
    'kuthu',
    'best',
    'of',
    'the',
    'and',
    'mix'
  };

  /// A cover for a genre/mood card: its own songs first, then songs by the
  /// artist in its name, then trending / new releases. [used] keeps cards
  /// from repeating the same picture.
  String _coverFor(AppState state, Genre g, Set<String> used) {
    String? pick(Iterable<Song> songs) {
      for (final s in songs) {
        if (s.coverUrl.isNotEmpty && used.add(s.coverUrl)) return s.coverUrl;
      }
      return null;
    }

    final words = g.name
        .toLowerCase()
        .split(RegExp(r'[^a-z]+'))
        .where((w) => w.length > 2 && !_genericWords.contains(w));
    return pick(state.songsForGenre(g)) ??
        pick(state.allSongs.where(
            (s) => words.any((w) => s.artist.toLowerCase().contains(w)))) ??
        pick([
          ...state.trendingSongs,
          ...state.newReleases,
          ...state.allSongs
        ]) ??
        '';
  }

  List<Widget> _browse(BuildContext context, AppState state) {
    final used = <String>{};

    Widget card(Genre g) {
      final color = Color(g.colorValue);
      final cover = _coverFor(state, g, used);
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => GenreDetailScreen(genreId: g.id))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: color),
              if (cover.isNotEmpty)
                CoverImage(cover, borderRadius: BorderRadius.zero),
              // Genre colour fades over the picture so each card keeps its colour
              // and the name stays readable.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [
                      color.withValues(alpha: 0.95),
                      color.withValues(alpha: 0.55),
                      Colors.black.withValues(alpha: 0.05)
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      g.isMood ? 'MOOD' : 'GENRE',
                      style: TextStyle(
                          color: AppColors.onImage.withValues(alpha: 0.85),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      g.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.onImage,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget grid(List<Genre> items) => GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
          shrinkWrap: true,
          padding: EdgeInsets.zero, // no extra safe-area gap under the grid
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.7,
          children: items.map(card).toList(),
        );

    return [
      const Text('Browse Genres',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      grid(state.genres.where((g) => !g.isMood).toList()),
      const SectionTitle('Moods'),
      grid(state.genres.where((g) => g.isMood).toList()),
    ];
  }

  List<Widget> _results(BuildContext context, AppState state, SearchResults r) {
    if (r.isEmpty) {
      return [
        const SizedBox(height: 60),
        Center(
            child: Text(_searching ? 'Searching…' : 'No results for "$_query"',
                style: const TextStyle(color: AppColors.textMuted))),
      ];
    }
    return [
      if (r.artists.isNotEmpty) ...[
        const Text('Artists',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        MediaRow(
          height: 170,
          itemCount: r.artists.length,
          itemBuilder: (ctx, i) {
            final a = r.artists[i];
            return MediaCard(
              imageUrl: a.photoUrl,
              title: a.name,
              subtitle: 'Artist',
              circle: true,
              size: 120,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ArtistDetailScreen(artistId: a.id))),
            );
          },
        ),
      ],
      if (r.albums.isNotEmpty) ...[
        const SectionTitle('Albums'),
        ...r.albums.map((al) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CoverImage(al.coverUrl,
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.circular(4)),
              title: Text(al.title),
              subtitle: Text('Album • ${al.artist} • ${al.releaseYear}'),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AlbumDetailScreen(albumId: al.id))),
            )),
      ],
      if (r.songs.isNotEmpty) ...[
        const SectionTitle('Songs'),
        ...r.songs.map((song) => SongListTile(song: song, queue: r.songs)),
      ],
    ];
  }
}
