import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../state/app_state.dart';
import 'widgets/cover_image.dart';
import '../theme/app_colors.dart';

/// Lyrics and "Up Next" queue, opened from the Now Playing screen.
class LyricsQueueScreen extends StatelessWidget {
  final int initialTab;
  const LyricsQueueScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final song = state.currentSong;

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          title: Text(song?.title ?? 'Now Playing', maxLines: 1, overflow: TextOverflow.ellipsis),
          bottom: const TabBar(
            indicatorColor: AppColors.accent,
            tabs: [Tab(text: 'Lyrics'), Tab(text: 'Up Next')],
          ),
        ),
        body: TabBarView(
          children: [
            _LyricsTab(state: state),
            _QueueTab(state: state),
          ],
        ),
      ),
    );
  }
}

class _LyricsTab extends StatelessWidget {
  final AppState state;
  const _LyricsTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final song = state.currentSong;
    if (song == null) return const Center(child: Text('Nothing playing', style: TextStyle(color: AppColors.textMuted)));
    return FutureBuilder<String>(
      // Same future for the same song, so playback ticks don't refetch.
      future: _lyricsFuture(state, song),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(color: AppColors.accent));
        }
        final text = snap.data ?? '';
        if (text.trim().isEmpty) {
          return const Center(child: Text('Lyrics are not available for this song.', style: TextStyle(color: AppColors.textMuted)));
        }
        return _lyricsView(text);
      },
    );
  }

  static final Map<String, Future<String>> _cache = {};

  static Future<String> _lyricsFuture(AppState state, Song song) =>
      _cache.putIfAbsent(song.id, () => state.lyricsFor(song).catchError((Object _) => ''));

  Widget _lyricsView(String lyrics) {
    // Static lyrics: highlight the line that matches playback progress so
    // the view follows the song even without time-synced data.
    final lines = lyrics.split('\n');
    final total = state.currentDuration.inMilliseconds;
    final progress = total > 0 ? state.currentPosition.inMilliseconds / total : 0.0;
    final activeLine = (progress * lines.length).floor().clamp(0, lines.length - 1);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFFDCE7FB), AppColors.bg], begin: Alignment.topCenter, end: Alignment.bottomCenter),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 80),
        itemCount: lines.length,
        itemBuilder: (_, i) {
          final line = lines[i];
          final isHeader = line.startsWith('[');
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              line,
              style: TextStyle(
                fontSize: isHeader ? 13 : 22,
                fontWeight: FontWeight.bold,
                color: isHeader ? AppColors.text38 : (i == activeLine ? AppColors.text : AppColors.text54),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _QueueTab extends StatelessWidget {
  final AppState state;
  const _QueueTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final current = state.currentSong;
    final upNext = state.upNext;

    return ListView(
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        if (current != null) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Now Playing', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: CoverImage(current.coverUrl, width: 48, height: 48, borderRadius: BorderRadius.circular(4)),
            title: Text(current.title, style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600)),
            subtitle: Text(current.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              const Expanded(child: Text('Up Next', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
              Text('Drag to reorder • swipe to remove', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ],
          ),
        ),
        if (upNext.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Queue is empty', style: TextStyle(color: AppColors.textMuted))),
          )
        else
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: upNext.length,
            onReorderItem: state.reorderUpNext,
            itemBuilder: (ctx, i) {
              final s = upNext[i];
              return Dismissible(
                key: ValueKey('q_${s.id}_$i'),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Color(0xFFE53935),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete_outline),
                ),
                onDismissed: (_) => state.removeFromUpNext(i),
                child: ListTile(
                  onTap: () => state.playFromUpNext(i),
                  leading: CoverImage(s.coverUrl, width: 48, height: 48, borderRadius: BorderRadius.circular(4)),
                  title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(s.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: AppColors.textMuted),
                        onPressed: () => state.removeFromUpNext(i),
                      ),
                      ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
