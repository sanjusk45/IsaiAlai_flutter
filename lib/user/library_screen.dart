import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'artist_detail_screen.dart';
import 'playlist_detail_screen.dart';
import 'playlists_screen.dart';
import 'widgets/cover_image.dart';
import 'widgets/song_list_tile.dart';
import 'widgets/song_options_sheet.dart';
import '../theme/app_colors.dart';
import '../widgets/glass.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          title: const Text('Your Library',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              icon: const Icon(Icons.playlist_play),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PlaylistsScreen())),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: AppColors.accent,
            tabs: [
              Tab(text: 'Liked Songs'),
              Tab(text: 'Playlists'),
              Tab(text: 'Artists'),
              Tab(text: 'Downloaded')
            ],
          ),
        ),
        body: const GlowBackground(
          child: TabBarView(
            children: [
              _LikedTab(),
              _PlaylistsTab(),
              _ArtistsTab(),
              _DownloadsTab()
            ],
          ),
        ),
      ),
    );
  }
}

Widget _empty(IconData icon, String text) => ListView(
      children: [
        const SizedBox(height: 120),
        Icon(icon, size: 56, color: AppColors.text24),
        const SizedBox(height: 12),
        Center(
            child: Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted))),
      ],
    );

class _LikedTab extends StatelessWidget {
  const _LikedTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final liked = state.likedSongs;
    return ListView(
      padding: const EdgeInsets.only(bottom: 300, left: 16, right: 16, top: 16),
      children: [
        GestureDetector(
          onTap: liked.isEmpty ? null : () => state.playAll(liked),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.hot, AppColors.accent]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.favorite, size: 40, color: AppColors.onImage),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Liked Songs',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onImage)),
                      Text('${liked.length} saved songs',
                          style: const TextStyle(color: Color(0xCCFFFFFF))),
                    ],
                  ),
                ),
                if (liked.isNotEmpty)
                  const Icon(Icons.play_circle_fill,
                      size: 40, color: AppColors.onImage),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (liked.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
                child: Text('Tap the heart on any song to save it here.',
                    style: TextStyle(color: AppColors.textMuted))),
          ),
        ...liked.map((song) => SongListTile(song: song, queue: liked)),
      ],
    );
  }
}

class _PlaylistsTab extends StatelessWidget {
  const _PlaylistsTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lists = state.playlists;
    return ListView(
      padding: const EdgeInsets.only(bottom: 300, top: 8),
      children: [
        ListTile(
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6)),
            child: const Icon(Icons.add, color: AppColors.accent),
          ),
          title: const Text('Create Playlist'),
          onTap: () async {
            final name = await promptText(context,
                title: 'New Playlist', hint: 'Playlist name');
            if (name != null && name.isNotEmpty) state.createPlaylist(name);
          },
        ),
        ...lists.map((pl) => ListTile(
              leading: CoverImage(pl.coverUrl,
                  width: 50,
                  height: 50,
                  borderRadius: BorderRadius.circular(6)),
              title: Text(pl.title),
              subtitle: Text('Playlist • ${pl.songs.length} songs'),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => PlaylistDetailScreen(playlistId: pl.id))),
            )),
      ],
    );
  }
}

class _ArtistsTab extends StatelessWidget {
  const _ArtistsTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final artists = state.followedArtists;
    if (artists.isEmpty)
      return _empty(Icons.person_outline,
          'Follow artists from their page\nto see them here.');
    return ListView(
      padding: const EdgeInsets.only(bottom: 300, top: 8),
      children: artists
          .map((a) => ListTile(
                leading: CoverImage(a.photoUrl,
                    width: 50,
                    height: 50,
                    circle: true,
                    placeholderIcon: Icons.person),
                title: Text(a.name),
                subtitle: const Text('Artist'),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ArtistDetailScreen(artistId: a.id))),
              ))
          .toList(),
    );
  }
}

class _DownloadsTab extends StatelessWidget {
  const _DownloadsTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final songs = state.downloadedSongs;
    if (songs.isEmpty)
      return _empty(Icons.download_outlined,
          'Use "Download" in a song\'s menu\nto listen offline.');
    return ListView(
      padding: const EdgeInsets.only(bottom: 300, left: 16, right: 16, top: 8),
      children: songs.map((s) => SongListTile(song: s, queue: songs)).toList(),
    );
  }
}
