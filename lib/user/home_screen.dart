import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'widgets/cover_image.dart';
import 'widgets/media_card.dart';
import 'widgets/song_list_tile.dart';
import '../models/movie.dart';
import '../models/search_results.dart';
import 'artist_detail_screen.dart';
import 'widgets/header_peek_gif.dart';
import 'movies_screen.dart';
import 'playlist_detail_screen.dart';
import 'profile_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/glass.dart';
import '../widgets/isai_logo.dart';
import 'playlists_screen.dart';
import 'search_screen.dart';
import 'song_list_screen.dart';
import '../models/song.dart';
import 'dart:async';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _openPlaylist(BuildContext context, String id) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => PlaylistDetailScreen(playlistId: id)));

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final firstName = state.profile?.name.split(' ').first ?? '';
    final recent = state.recentlyPlayed;
    final trending = state.trendingSongs;
    final featured = state.featuredPlaylists;
    final mixes = state.recommendedMixes;
    final releases = state.newReleases;
    // 8D mixes: the current hits, played with the 8D orbit on.
    final seen = <String>{};
    final mix8d = [...trending, ...releases]
        .where((s) => seen.add(s.id))
        .take(12)
        .toList();

    void seeAll(String title, List<Song> Function(AppState s) songsOf,
            {bool card = false}) =>
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => SongListScreen(
                  title: title, songsOf: songsOf, cardPlayer: card)),
        );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlowBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: AppColors.accent,
            onRefresh: state.loadCatalog,
            child: state.allSongs.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 160),
                      Center(
                        child: state.catalogLoading
                            ? const CircularProgressIndicator(
                                color: AppColors.accent)
                            : Column(
                                children: [
                                  Text(state.catalogError ?? 'No songs yet',
                                      style: const TextStyle(
                                          color: AppColors.textMuted)),
                                  TextButton(
                                      onPressed: state.loadCatalog,
                                      child: const Text('Retry')),
                                ],
                              ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.only(
                        bottom: 300, left: 16, right: 16, top: 8),
                    children: [
                      _HomeHeader(
                          state: state,
                          greeting: firstName.isEmpty
                              ? _greeting()
                              : '${_greeting()}, $firstName'),
                      const SizedBox(height: 16),
                      if (trending.isNotEmpty)
                        _HeroBanner(songs: trending.take(5).toList()),
                      const SizedBox(height: 16),
                      const _QuickActions(),
                      if (recent.isNotEmpty) ...[
                        SectionTitle('Recently Played',
                            icon: Icons.history_rounded,
                            onSeeAll: () => seeAll(
                                'Recently Played', (s) => s.recentlyPlayed)),
                        MediaRow(
                          itemCount: recent.length,
                          itemBuilder: (ctx, i) {
                            final song = recent[i];
                            return MediaCard(
                              imageUrl: song.coverUrl,
                              title: song.title,
                              subtitle: song.artist,
                              badge8d: state.spatial8dAvailable,
                              onTap: () => state.playSong(song, queue: recent),
                            );
                          },
                        ),
                      ],
                      SectionTitle('Trending Now',
                          icon: Icons.local_fire_department_rounded,
                          onSeeAll: () => seeAll(
                              'Trending Now', (s) => s.trendingSongs,
                              card: true)),
                      MediaRow(
                        itemCount: trending.length,
                        itemBuilder: (ctx, i) {
                          final song = trending[i];
                          return MediaCard(
                            imageUrl: song.coverUrl,
                            title: song.title,
                            subtitle: song.artist,
                            rank: i + 1,
                            onTap: () => state.playSong(song,
                                queue: trending, cardPlayer: true),
                          );
                        },
                      ),
                      if (releases.isNotEmpty) ...[
                        SectionTitle('New Releases',
                            icon: Icons.new_releases_rounded,
                            onSeeAll: () => seeAll(
                                'New Releases', (s) => s.newReleases,
                                card: true)),
                        MediaRow(
                          itemCount: releases.length,
                          itemBuilder: (ctx, i) {
                            final song = releases[i];
                            return MediaCard(
                                imageUrl: song.coverUrl,
                                title: song.title,
                                subtitle: song.artist,
                                onTap: () => state.playSong(song,
                                    queue: releases, cardPlayer: true));
                          },
                        ),
                      ],
                      const _HeroesRow(),
                      if (state.spatial8dAvailable && mix8d.isNotEmpty) ...[
                        SectionTitle(
                          '8D Tamil Spatial Mixes',
                          icon: Icons.surround_sound_rounded,
                          onSeeAll: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SongListScreen(
                                title: '8D Tamil Spatial Mixes',
                                songsOf: (s) {
                                  final seen = <String>{};
                                  return [
                                    ...s.trendingSongs,
                                    ...s.newReleases,
                                    ...s.allSongs
                                  ]
                                      .where((x) => seen.add(x.id))
                                      .take(40)
                                      .toList();
                                },
                                spatial8d: true,
                              ),
                            ),
                          ),
                        ),
                        MediaRow(
                          itemCount: mix8d.length,
                          itemBuilder: (ctx, i) {
                            final song = mix8d[i];
                            return MediaCard(
                              imageUrl: song.coverUrl,
                              title: song.title,
                              subtitle: '8D • ${song.artist}',
                              badge8d: true,
                              onTap: () => state.play8d(song, mix8d),
                            );
                          },
                        ),
                      ],
                      const _MoviesRow(),
                      if (featured.isNotEmpty) ...[
                        const SectionTitle('Featured Playlists'),
                        MediaRow(
                          itemCount: featured.length,
                          itemBuilder: (ctx, i) {
                            final p = featured[i];
                            return MediaCard(
                                imageUrl: p.coverUrl,
                                title: p.title,
                                subtitle: '${p.songs.length} songs',
                                onTap: () => _openPlaylist(context, p.id));
                          },
                        ),
                      ],
                      if (mixes.isNotEmpty) ...[
                        const SectionTitle('Recommended Mixes'),
                        MediaRow(
                          itemCount: mixes.length,
                          itemBuilder: (ctx, i) {
                            final p = mixes[i];
                            return MediaCard(
                                imageUrl: p.coverUrl,
                                title: p.title,
                                subtitle: p.description,
                                onTap: () => _openPlaylist(context, p.id));
                          },
                        ),
                      ],
                      const SectionTitle('All Tamil Songs'),
                      ...state.allSongs.map((song) => SongListTile(song: song)),
                      if (state.canLoadMore)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: state.loadingMore
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.accent))
                                : OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                          color: AppColors.text24),
                                      shape: const StadiumBorder(),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 24, vertical: 12),
                                    ),
                                    onPressed: state.loadMoreSongs,
                                    icon: const Icon(Icons.expand_more,
                                        color: AppColors.text),
                                    label: const Text('Load More',
                                        style:
                                            TextStyle(color: AppColors.text)),
                                  ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Latest Tamil movies from the server, with a link to the full list.
class _MoviesRow extends StatefulWidget {
  const _MoviesRow();

  @override
  State<_MoviesRow> createState() => _MoviesRowState();
}

class _MoviesRowState extends State<_MoviesRow> {
  late Future<List<Movie>> _future;

  @override
  void initState() {
    super.initState();
    _future = context
        .read<AppState>()
        .loadMovies()
        .catchError((Object _) => <Movie>[]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Movie>>(
      future: _future,
      builder: (context, snap) {
        final movies = snap.data ?? const <Movie>[];
        if (movies.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'Tamil Movies',
              icon: Icons.movie_rounded,
              onSeeAll: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const MoviesScreen())),
            ),
            SizedBox(
              height: 230,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: movies.length > 12 ? 12 : movies.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (ctx, i) =>
                    SizedBox(width: 130, child: MovieCard(movie: movies[i])),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Tamil heroes: tap for their songs and movie albums.
/// Tamil heroes shown on Home (first 7) and in "See all".
const tamilHeroes = [
  'Vijay',
  'Ajith Kumar',
  'Rajinikanth',
  'Suriya',
  'Dhanush',
  'Sivakarthikeyan',
  'Vikram',
  'Kamal Haasan',
  'Karthi',
  'Vijay Sethupathi',
  'Silambarasan',
  'Jayam Ravi',
  'Arya',
  'Vishal',
];

// Shared so each hero's photo is fetched once per app run.
final Map<String, Future<ArtistPage?>> _heroPages = {};

Future<ArtistPage?> _heroPage(BuildContext context, String name) =>
    _heroPages.putIfAbsent(
        name,
        () => context
            .read<AppState>()
            .loadArtistPage(name)
            .catchError((Object _) => null));

class _HeroesRow extends StatelessWidget {
  const _HeroesRow();

  @override
  Widget build(BuildContext context) {
    const shown = 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          'Tamil Heroes & Movies',
          icon: Icons.star_rounded,
          onSeeAll: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const TamilHeroesScreen())),
        ),
        MediaRow(
          itemCount: shown,
          itemBuilder: (ctx, i) {
            final name = tamilHeroes[i];
            return FutureBuilder<ArtistPage?>(
              future: _heroPage(context, name),
              builder: (ctx, snap) {
                final photo = snap.data?.artist.photoUrl ?? '';
                return MediaCard(
                  imageUrl: photo,
                  title: name,
                  subtitle: 'Hero',
                  circle: true,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => ArtistDetailScreen(artistId: name))),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

/// Top bar: logo + IsaiAlai + greeting, glass search and profile buttons.
class _HomeHeader extends StatelessWidget {
  final AppState state;
  final String greeting;
  const _HomeHeader({required this.state, required this.greeting});

  @override
  Widget build(BuildContext context) {
    Widget circle(Widget child, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          child: Glass(
              shape: BoxShape.circle,
              tint: AppColors.glassStrong,
              child:
                  SizedBox(width: 44, height: 44, child: Center(child: child))),
        );
    return Row(
      children: [
        const IsaiLogo(width: 58, drawn: true),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('IsaiAlai',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.text,
                      height: 1.1)),
              Text(greeting,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ),
        // Peek GIF in the empty space before the search button.
        const HeaderPeekGif(),
        const SizedBox(width: 6),
        circle(
          const Icon(Icons.search_rounded, color: AppColors.text),
          () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const SearchScreen())),
        ),
        const SizedBox(width: 8),
        circle(
          state.profile != null && state.profile!.avatarUrl.isNotEmpty
              ? CoverImage(state.profile!.avatarUrl,
                  width: 38,
                  height: 38,
                  circle: true,
                  placeholderIcon: Icons.person)
              : const Icon(Icons.person_rounded, color: AppColors.text),
          () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ProfileScreen())),
        ),
      ],
    );
  }
}

/// "Tamil Hits — Feel the music" banner that slides through the top songs.
class _HeroBanner extends StatefulWidget {
  final List<Song> songs;
  const _HeroBanner({required this.songs});

  @override
  State<_HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<_HeroBanner> {
  final _pages = PageController();
  int _index = 0;
  Timer? _auto;

  @override
  void initState() {
    super.initState();
    _auto = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_pages.hasClients || widget.songs.length < 2) return;
      _pages.animateToPage((_index + 1) % widget.songs.length,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final songs = widget.songs;
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _pages,
            itemCount: songs.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (ctx, i) {
              final song = songs[i];
              return GestureDetector(
                onTap: () =>
                    state.playSong(song, queue: songs, cardPlayer: true),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.25),
                          blurRadius: 20,
                          offset: const Offset(0, 10))
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CoverImage(song.coverUrl),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                Color(0xEE0B3FB8),
                                Color(0x991E63E9),
                                Color(0x001E63E9)
                              ],
                              stops: [0, 0.5, 1],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Tamil Hits',
                                  style: TextStyle(
                                      color: AppColors.onImage,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900)),
                              const Text('Feel the music...',
                                  style: TextStyle(
                                      color: Color(0xDDFFFFFF), fontSize: 14)),
                              const Spacer(),
                              SizedBox(
                                width: 180,
                                child: Text(song.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: AppColors.onImage,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding:
                                    const EdgeInsets.fromLTRB(10, 7, 16, 7),
                                decoration: BoxDecoration(
                                  color: AppColors.onImage,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.15),
                                        blurRadius: 10)
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.play_circle_fill_rounded,
                                        color: AppColors.accent, size: 20),
                                    SizedBox(width: 6),
                                    Text('Play Now',
                                        style: TextStyle(
                                            color: AppColors.accent,
                                            fontWeight: FontWeight.w800)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < songs.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _index ? AppColors.accent : AppColors.text24,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Glass shortcuts: Favourites, Playlists, Downloads, Trending.
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    void songs(String title, List<Song> Function(AppState s) of, String empty,
            {bool card = false}) =>
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => SongListScreen(
                  title: title,
                  songsOf: of,
                  emptyText: empty,
                  cardPlayer: card)),
        );

    Widget item(IconData icon, String label, Color color, VoidCallback onTap) =>
        Expanded(
          child: GestureDetector(
            onTap: onTap,
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                        colors: [color.withValues(alpha: 0.85), color]),
                    boxShadow: [
                      BoxShadow(
                          color: color.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4))
                    ],
                  ),
                  child: Icon(icon, color: AppColors.onImage, size: 22),
                ),
                const SizedBox(height: 6),
                Text(label,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text)),
              ],
            ),
          ),
        );

    return Glass(
      radius: 22,
      tint: AppColors.glassStrong,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          item(
              Icons.favorite_rounded,
              'Favourites',
              AppColors.hot,
              () => songs('Favourites', (s) => s.likedSongs,
                  'Tap the heart on a song to add it here.')),
          item(
              Icons.queue_music_rounded,
              'Playlists',
              const Color(0xFF7C4DFF),
              () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PlaylistsScreen()))),
          item(
              Icons.download_rounded,
              'Downloads',
              const Color(0xFF22B573),
              () => songs('Downloads', (s) => s.downloadedSongs,
                  'Downloaded songs appear here.')),
          item(
              Icons.local_fire_department_rounded,
              'Trending',
              const Color(0xFFFF8A1F),
              () => songs('Trending Now', (s) => s.trendingSongs,
                  'Trending songs are loading.',
                  card: true)),
        ],
      ),
    );
  }
}

/// "See all" for Tamil Heroes: a grid of every hero; tap for songs and movies.
class TamilHeroesScreen extends StatelessWidget {
  const TamilHeroesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final columns = width > 900 ? 6 : (width > 600 ? 4 : 3);
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
          title: const Text('Tamil Heroes & Movies',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: GlowBackground(
        child: GridView.builder(
          padding: EdgeInsets.fromLTRB(16,
              MediaQuery.of(context).padding.top + kToolbarHeight + 12, 16, 40),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 16,
            crossAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemCount: tamilHeroes.length,
          itemBuilder: (ctx, i) {
            final name = tamilHeroes[i];
            return FutureBuilder<ArtistPage?>(
              future: _heroPage(context, name),
              builder: (ctx, snap) => GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ArtistDetailScreen(artistId: name))),
                child: Column(
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.progressGradient),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                              shape: BoxShape.circle, color: AppColors.surface),
                          child: CoverImage(snap.data?.artist.photoUrl ?? '',
                              circle: true, placeholderIcon: Icons.person),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.text)),
                    const Text('Hero',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
