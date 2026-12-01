import '../../models/album.dart';
import '../../models/artist.dart';
import '../../models/dashboard_stats.dart';
import '../../models/genre.dart';
import '../../models/movie.dart';
import '../../models/platform_user.dart';
import '../../models/playlist.dart';
import '../../models/report.dart';
import '../../models/song.dart';
import '../../models/user_role.dart';

/// JSON from the SoundWave API -> app models.
class ApiMap {
  ApiMap._();

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  static String _s(dynamic v) => v == null ? '' : v.toString();
  static int _i(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0);
  static DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

  static String monthYear(DateTime? d) => d == null ? '' : '${_months[d.month - 1]} ${d.year}';

  static String ago(DateTime? d) {
    if (d == null) return 'Never';
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 2) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    if (diff.inDays < 1) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 30) return '${diff.inDays} days ago';
    return monthYear(d);
  }

  /// TrackOut / snapshot rows -> Song.
  static Song song(Map<String, dynamic> j) {
    final seconds = _i(j['duration_seconds'] ?? j['duration']);
    return Song(
      id: _s(j['id'] ?? j['track_id']),
      title: _s(j['title']),
      artist: _s(j['artist']),
      album: _s(j['album']),
      duration: Duration(seconds: seconds),
      coverUrl: _s(j['cover_url']),
      genre: _s(j['genre']),
      audioUrl: _s(j['audio_url']),
      source: _s(j['source']).isEmpty ? 'SoundWave' : _s(j['source']),
      playCount: _i(j['play_count']),
    );
  }

  static List<Song> songs(dynamic list) =>
      (list as List? ?? const []).whereType<Map>().map((e) => song(Map<String, dynamic>.from(e))).toList();

  static Map<String, dynamic> trackRef(Song s) => {
        'title': s.title,
        'artist': s.artist,
        'album': s.album,
        'cover_url': s.coverUrl,
        'audio_url': s.audioUrl,
        'duration_seconds': s.duration.inSeconds,
        'source': s.source,
      };

  static Artist artist(Map<String, dynamic> j) => Artist(
        id: _s(j['id']),
        name: _s(j['name']),
        photoUrl: _s(j['photo_url']),
        bio: _s(j['bio']),
        monthlyListeners: _i(j['monthly_listeners']),
      );

  static Album album(Map<String, dynamic> j) => Album(
        id: _s(j['id']),
        title: _s(j['title']),
        artist: _s(j['artist_name']),
        coverUrl: _s(j['cover_url']),
        releaseYear: _i(j['release_year']),
        label: _s(j['label']),
      );

  static Genre genre(Map<String, dynamic> j, Map<String, String> namesById) => Genre(
        id: _s(j['id']),
        name: _s(j['name']),
        colorValue: _i(j['color_value']),
        isMood: j['is_mood'] == true,
        includesGenres: [
          for (final id in (j['includes_genre_ids'] as List? ?? const [])) if (namesById[id] != null) namesById[id]!,
        ],
      );

  static Playlist playlist(Map<String, dynamic> j) => Playlist(
        id: _s(j['id']),
        title: _s(j['title']),
        coverUrl: _s(j['cover_url']),
        description: _s(j['description']),
        songs: songs(j['songs']),
        isOfficial: j['is_official'] == true,
        isFeatured: j['is_featured'] == true,
      );

  static UserRole role(dynamic v) => switch (_s(v)) {
        'admin' => UserRole.admin,
        'moderator' => UserRole.moderator,
        _ => UserRole.user,
      };

  static String roleName(UserRole r) => switch (r) {
        UserRole.admin => 'admin',
        UserRole.moderator => 'moderator',
        UserRole.user => 'user',
      };

  static PlatformUser user(Map<String, dynamic> j) => PlatformUser(
        id: _s(j['id']),
        name: _s(j['name']),
        email: _s(j['email']),
        role: role(j['role']),
        joinedDate: monthYear(_date(j['created_at'])),
        isBanned: j['is_banned'] == true,
        isSuspended: j['is_suspended'] == true,
        lastActive: ago(_date(j['last_active_at'])),
        avatarUrl: _s(j['avatar_url']),
        bio: _s(j['bio']),
      );

  static ReportStatus reportStatus(dynamic v) => switch (_s(v)) {
        'resolved' => ReportStatus.resolved,
        'dismissed' => ReportStatus.dismissed,
        _ => ReportStatus.open,
      };

  static UserReport report(Map<String, dynamic> j) => UserReport(
        id: _s(j['id']),
        songId: _s(j['track_id']),
        songTitle: _s(j['track_title']),
        reportedBy: _s(j['reporter_name']),
        type: _s(j['type']),
        message: _s(j['message']),
        createdAt: _date(j['created_at']) ?? DateTime.now(),
        status: reportStatus(j['status']),
      );

  static ScanLog scanLog(Map<String, dynamic> j) => ScanLog(
        id: _s(j['id']),
        songTitle: _s(j['track_title']),
        scanType: _s(j['scan_type']),
        result: switch (_s(j['result'])) {
          'flagged' => ScanResult.flagged,
          'failed' => ScanResult.failed,
          _ => ScanResult.passed,
        },
        detail: _s(j['detail']),
        scannedAt: _date(j['created_at']) ?? DateTime.now(),
      );

  static DashboardStats dashboard(Map<String, dynamic> j) => DashboardStats(
        totalUsers: _i(j['total_users']),
        totalSongs: _i(j['total_songs']),
        streamsToday: _i(j['streams_today']),
        streamsThisMonth: _i(j['streams_this_month']),
        storageUsedMb: (j['storage_used_mb'] as num? ?? 0).toDouble(),
        storageQuotaMb: (j['storage_quota_mb'] as num? ?? 0).toDouble(),
      );

  static Movie movie(Map<String, dynamic> j) => Movie(
        id: _s(j['id']),
        title: _s(j['title']),
        releaseYear: j['release_year'] == null ? null : _i(j['release_year']),
        language: _s(j['language']),
        genre: _s(j['genre']),
        status: _s(j['status']),
        directorName: _s(j['director_name']),
        musicDirectorName: _s(j['music_director_name']),
        productionHouse: _s(j['production_house']),
        posterUrl: _s(j['poster_url']),
        synopsis: _s(j['synopsis']),
        runtimeMinutes: j['runtime_minutes'] == null ? null : _i(j['runtime_minutes']),
        heroes: [for (final h in (j['heroes'] as List? ?? const [])) h.toString()],
        songCount: _i(j['song_count']),
      );

  static CastMember cast(Map<String, dynamic> j) => CastMember(
        artistId: _s(j['artist_id']),
        name: _s(j['name']),
        photoUrl: _s(j['photo_url']),
        role: _s(j['role']),
        characterName: _s(j['character_name']),
      );
}
