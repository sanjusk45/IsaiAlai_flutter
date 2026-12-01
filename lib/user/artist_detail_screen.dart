import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'album_detail_screen.dart';
import 'widgets/cover_image.dart';
import 'widgets/media_card.dart';
import 'widgets/mini_player_widget.dart';
import 'widgets/song_list_tile.dart';
import '../theme/app_colors.dart';

class ArtistDetailScreen extends StatefulWidget {
  /// Our artist id (ar_...), a JioSaavn id (saavn_...) or an artist name.
  final String artistId;
  const ArtistDetailScreen({super.key, required this.artistId});

  @override
  State<ArtistDetailScreen> createState() => _ArtistDetailScreenState();
}

class _ArtistDetailScreenState extends State<ArtistDetailScreen> {
  ArtistPage? _page;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final page = await context.read<AppState>().loadArtistPage(widget.artistId);
      if (mounted) setState(() => _page = page);
    } catch (e) {
      debugPrint('Artist page failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _compact(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}K';
    return '$n';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final artist = _page?.artist ?? state.artistById(widget.artistId);
    if (artist == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: _loading
              ? const CircularProgressIndicator(color: AppColors.accent)
              : const Text('Artist not found.'),
        ),
      );
    }
    final songs = _page?.songs ?? state.songsByArtist(artist);
    final albums = _page?.albums ?? state.albumsByArtist(artist);
    final following = state.isFollowing(artist.id);

    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                backgroundColor: AppColors.bg,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Material(
                    color: AppColors.glassStrong,
                    shape: const CircleBorder(),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsetsDirectional.fromSTEB(56, 0, 16, 14),
                  expandedTitleScale: 1.35,
                  title: Text(
                    artist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text, fontSize: 20),
                  ),
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      CoverImage(artist.photoUrl, placeholderIcon: Icons.person),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [Colors.transparent, AppColors.bg], begin: Alignment.center, end: Alignment.bottomCenter),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 300),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            artist.monthlyListeners > 0 ? '${_compact(artist.monthlyListeners)} monthly listeners' : 'Artist',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: following ? AppColors.accent : AppColors.text54),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: () => state.toggleFollow(artist.id),
                          child: Text(following ? 'Following' : 'Follow',
                              style: TextStyle(color: following ? AppColors.accent : AppColors.text)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    PlayShuffleButtons(
                      onPlay: songs.isEmpty ? null : () => state.playAll(songs),
                      onShuffle: songs.isEmpty ? null : () => state.playAll(songs, shuffle: true),
                    ),
                    const SectionTitle('Popular'),
                    if (songs.isEmpty && _loading)
                      const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: AppColors.accent))),
                    if (songs.isEmpty && !_loading) const Text('No tracks yet.', style: TextStyle(color: AppColors.textMuted)),
                    ...songs.map((s) => SongListTile(song: s, queue: songs)),
                    if (albums.isNotEmpty) ...[
                      const SectionTitle('Albums'),
                      MediaRow(
                        itemCount: albums.length,
                        itemBuilder: (ctx, i) {
                          final al = albums[i];
                          return MediaCard(
                            imageUrl: al.coverUrl,
                            title: al.title,
                            subtitle: '${al.releaseYear}',
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlbumDetailScreen(albumId: al.id))),
                          );
                        },
                      ),
                    ],
                    if (artist.bio.isNotEmpty) ...[
                      const SectionTitle('About'),
                      Text(artist.bio, style: const TextStyle(color: AppColors.text70, height: 1.4)),
                    ],
                  ]),
                ),
              ),
            ],
          ),
          const Positioned(left: 8, right: 8, bottom: 8, child: MiniPlayerWidget()),
        ],
      ),
    );
  }
}
