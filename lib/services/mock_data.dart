import '../models/album.dart';
import '../models/artist.dart';
import '../models/genre.dart';
import '../models/platform_user.dart';
import '../models/playlist.dart';
import '../models/report.dart';
import '../models/song.dart';
import '../models/user_role.dart';

/// Seed data for the offline mock backend.
///
/// Everything the app shows comes from here through [MockDatabase], never from
/// widgets or AppState directly. When a real backend is ready, swap the mock
/// services in `main.dart` for API-backed ones; nothing else has to change.
class MockSeed {
  MockSeed._();

  static const _img = 'https://images.unsplash.com/photo-';

  static const String defaultCover = '${_img}1511671782779-c97d3d27a1d4?w=500&q=80';
  static const String defaultAvatar = '${_img}1535713875002-d1d0cf377fde?w=400&q=80';

  /// Ready-made covers offered when editing a playlist, album or track.
  static const List<String> coverChoices = [
    '${_img}1514525253161-7a46d19cd819?w=500&q=80',
    '${_img}1470225620780-dba8ba36b745?w=500&q=80',
    '${_img}1511671782779-c97d3d27a1d4?w=500&q=80',
    '${_img}1493225457124-a3eb161ffa5f?w=500&q=80',
    '${_img}1508700115892-45ecd05ae2ad?w=500&q=80',
    '${_img}1518609878373-06d740f60d8b?w=500&q=80',
    '${_img}1459749411175-04bf5292ceea?w=500&q=80',
  ];

  static const List<String> avatarChoices = [
    '${_img}1535713875002-d1d0cf377fde?w=400&q=80',
    '${_img}1507003211169-0a1dd7228f2d?w=400&q=80',
    '${_img}1500648767791-00dcc994a43e?w=400&q=80',
    '${_img}1494790108377-be9c29b29330?w=400&q=80',
    '${_img}1438761681033-6461ffad8d80?w=400&q=80',
    '${_img}1506794778202-cad84cf45f1d?w=400&q=80',
  ];

  // Placeholder text only: real lyrics must come from a licensed provider.
  static String _lyrics(String title) => '''
[Verse 1]
$title — sample lyric line one
Sample lyric line two

[Chorus]
Lyrics are placeholders in mock mode
They will load from the server once it is connected

[Verse 2]
Sample lyric line five
Sample lyric line six''';

  static List<Song> songs() => [
        Song(
          id: '1',
          title: 'Naa Ready',
          artist: 'Anirudh Ravichander, Thalapathy Vijay',
          album: 'Leo',
          duration: const Duration(minutes: 4, seconds: 8),
          coverUrl: '${_img}1514525253161-7a46d19cd819?w=500&q=80',
          genre: 'Tamil Kuthu',
          audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
          lyrics: _lyrics('Naa Ready'),
          playCount: 18420,
          fileSizeMb: 9.6,
        ),
        Song(
          id: '2',
          title: 'Hukum - Thalaivar Alappara',
          artist: 'Anirudh Ravichander, Super Subu',
          album: 'Jailer',
          duration: const Duration(minutes: 3, seconds: 27),
          coverUrl: '${_img}1470225620780-dba8ba36b745?w=500&q=80',
          genre: 'Tamil Kuthu',
          audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
          lyrics: _lyrics('Hukum'),
          playCount: 22310,
          fileSizeMb: 8.1,
        ),
        Song(
          id: '3',
          title: 'Arabic Kuthu',
          artist: 'Anirudh Ravichander, Jonita Gandhi',
          album: 'Beast',
          duration: const Duration(minutes: 4, seconds: 40),
          coverUrl: '${_img}1511671782779-c97d3d27a1d4?w=500&q=80',
          genre: 'Anirudh Hits',
          audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
          lyrics: _lyrics('Arabic Kuthu'),
          playCount: 30110,
          fileSizeMb: 10.9,
        ),
        Song(
          id: '4',
          title: 'Badass',
          artist: 'Anirudh Ravichander',
          album: 'Leo',
          duration: const Duration(minutes: 3, seconds: 50),
          coverUrl: '${_img}1514525253161-7a46d19cd819?w=500&q=80',
          genre: 'Anirudh Hits',
          audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
          lyrics: _lyrics('Badass'),
          playCount: 15890,
          fileSizeMb: 8.9,
        ),
        Song(
          id: '5',
          title: 'Marakkuma Nenjam',
          artist: 'A.R. Rahman',
          album: 'Vendhu Thanindhathu Kaadu',
          duration: const Duration(minutes: 4, seconds: 15),
          coverUrl: '${_img}1493225457124-a3eb161ffa5f?w=500&q=80',
          genre: 'AR Rahman Classics',
          audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-5.mp3',
          lyrics: _lyrics('Marakkuma Nenjam'),
          playCount: 12040,
          fileSizeMb: 9.8,
        ),
        Song(
          id: '6',
          title: 'Aalaporaan Thamizhan',
          artist: 'A.R. Rahman, Kailash Kher',
          album: 'Mersal',
          duration: const Duration(minutes: 5, seconds: 48),
          coverUrl: '${_img}1508700115892-45ecd05ae2ad?w=500&q=80',
          genre: 'AR Rahman Classics',
          audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-6.mp3',
          lyrics: _lyrics('Aalaporaan Thamizhan'),
          playCount: 26700,
          fileSizeMb: 13.3,
        ),
        Song(
          id: '7',
          title: 'High on Love',
          artist: 'Yuvan Shankar Raja, Sid Sriram',
          album: 'Pyaar Prema Kaadhal',
          duration: const Duration(minutes: 4, seconds: 0),
          coverUrl: '${_img}1518609878373-06d740f60d8b?w=500&q=80',
          genre: 'Yuvan Vibes',
          audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-7.mp3',
          lyrics: _lyrics('High on Love'),
          playCount: 19950,
          fileSizeMb: 9.2,
        ),
        Song(
          id: '8',
          title: 'En Rojaa Neeye',
          artist: 'Hesham Abdul Wahab, Sid Sriram',
          album: 'Kushi (Tamil)',
          duration: const Duration(minutes: 3, seconds: 55),
          coverUrl: '${_img}1459749411175-04bf5292ceea?w=500&q=80',
          genre: 'Sid Sriram Melodies',
          audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-8.mp3',
          lyrics: _lyrics('En Rojaa Neeye'),
          playCount: 14200,
          fileSizeMb: 9.0,
        ),
      ];

  static List<Artist> artists() => const [
        Artist(
          id: 'a1',
          name: 'Anirudh Ravichander',
          photoUrl: '${_img}1507003211169-0a1dd7228f2d?w=400&q=80',
          bio: 'Composer and singer known for high-energy Tamil chartbusters.',
          monthlyListeners: 1250000,
        ),
        Artist(
          id: 'a2',
          name: 'A.R. Rahman',
          photoUrl: '${_img}1500648767791-00dcc994a43e?w=400&q=80',
          bio: 'Oscar-winning composer whose Tamil soundtracks span three decades.',
          monthlyListeners: 1480000,
        ),
        Artist(
          id: 'a3',
          name: 'Yuvan Shankar Raja',
          photoUrl: '${_img}1506794778202-cad84cf45f1d?w=400&q=80',
          bio: 'Composer celebrated for romantic melodies and stylish background scores.',
          monthlyListeners: 860000,
        ),
        Artist(
          id: 'a4',
          name: 'Sid Sriram',
          photoUrl: '${_img}1535713875002-d1d0cf377fde?w=400&q=80',
          bio: 'Playback singer with a soulful, Carnatic-influenced voice.',
          monthlyListeners: 990000,
        ),
        Artist(
          id: 'a5',
          name: 'Hesham Abdul Wahab',
          photoUrl: '${_img}1494790108377-be9c29b29330?w=400&q=80',
          bio: 'Composer and singer behind melodic South Indian film albums.',
          monthlyListeners: 410000,
        ),
      ];

  static List<Album> albums() => const [
        Album(id: 'al1', title: 'Leo', artist: 'Anirudh Ravichander', coverUrl: '${_img}1514525253161-7a46d19cd819?w=500&q=80', releaseYear: 2023, label: 'Sony Music South'),
        Album(id: 'al2', title: 'Jailer', artist: 'Anirudh Ravichander', coverUrl: '${_img}1470225620780-dba8ba36b745?w=500&q=80', releaseYear: 2023, label: 'Sun Pictures'),
        Album(id: 'al3', title: 'Beast', artist: 'Anirudh Ravichander', coverUrl: '${_img}1511671782779-c97d3d27a1d4?w=500&q=80', releaseYear: 2022, label: 'Sun Pictures'),
        Album(id: 'al4', title: 'Vendhu Thanindhathu Kaadu', artist: 'A.R. Rahman', coverUrl: '${_img}1493225457124-a3eb161ffa5f?w=500&q=80', releaseYear: 2022, label: 'Think Music'),
        Album(id: 'al5', title: 'Mersal', artist: 'A.R. Rahman', coverUrl: '${_img}1508700115892-45ecd05ae2ad?w=500&q=80', releaseYear: 2017, label: 'Sony Music South'),
        Album(id: 'al6', title: 'Pyaar Prema Kaadhal', artist: 'Yuvan Shankar Raja', coverUrl: '${_img}1518609878373-06d740f60d8b?w=500&q=80', releaseYear: 2018, label: 'U1 Records'),
        Album(id: 'al7', title: 'Kushi (Tamil)', artist: 'Hesham Abdul Wahab', coverUrl: '${_img}1459749411175-04bf5292ceea?w=500&q=80', releaseYear: 2023, label: 'Sony Music South'),
      ];

  static List<Genre> genres() => const [
        Genre(id: 'g1', name: 'Tamil Kuthu', colorValue: 0xFFE8115B),
        Genre(id: 'g2', name: 'Anirudh Hits', colorValue: 0xFF1E3264),
        Genre(id: 'g3', name: 'AR Rahman Classics', colorValue: 0xFF8D67AB),
        Genre(id: 'g4', name: 'Yuvan Vibes', colorValue: 0xFFE1118C),
        Genre(id: 'g5', name: 'Sid Sriram Melodies', colorValue: 0xFF148A08),
        Genre(id: 'm1', name: 'Chill', colorValue: 0xFF477D95, isMood: true, includesGenres: ['Sid Sriram Melodies', 'AR Rahman Classics']),
        Genre(id: 'm2', name: 'Workout', colorValue: 0xFFBA5D07, isMood: true, includesGenres: ['Tamil Kuthu', 'Anirudh Hits']),
        Genre(id: 'm3', name: 'Lo-Fi', colorValue: 0xFF503750, isMood: true, includesGenres: ['Yuvan Vibes', 'Sid Sriram Melodies']),
        Genre(id: 'm4', name: 'Romance', colorValue: 0xFFDC148C, isMood: true, includesGenres: ['Yuvan Vibes', 'Sid Sriram Melodies']),
        Genre(id: 'm5', name: 'Party', colorValue: 0xFFAF2896, isMood: true, includesGenres: ['Tamil Kuthu', 'Anirudh Hits']),
      ];

  static List<Playlist> officialPlaylists(List<Song> songs) => [
        Playlist(
          id: 'p1',
          title: 'Anirudh Explosion',
          description: 'The biggest Anirudh bangers in one place.',
          coverUrl: '${_img}1514525253161-7a46d19cd819?w=500&q=80',
          songs: songs.where((s) => s.artist.contains('Anirudh')).toList(),
          isOfficial: true,
          isFeatured: true,
        ),
        Playlist(
          id: 'p2',
          title: 'AR Rahman Heartstrings',
          description: 'Timeless Rahman melodies.',
          coverUrl: '${_img}1493225457124-a3eb161ffa5f?w=500&q=80',
          songs: songs.where((s) => s.artist.contains('Rahman')).toList(),
          isOfficial: true,
          isFeatured: true,
        ),
        Playlist(
          id: 'p3',
          title: 'Sid Sriram Soul',
          description: 'Soft vocals for late nights.',
          coverUrl: '${_img}1459749411175-04bf5292ceea?w=500&q=80',
          songs: songs.where((s) => s.artist.contains('Sid Sriram')).toList(),
          isOfficial: true,
        ),
      ];

  /// Mock accounts. Passwords exist only in this offline seed.
  static List<MockAccount> accounts() => [
        MockAccount(
          password: 'admin123',
          user: const PlatformUser(
            id: 'u1',
            name: 'Sanjai Kumar',
            email: 'admin@soundwave.local',
            role: UserRole.admin,
            joinedDate: 'Jan 2026',
            totalStreams: 1240,
            avatarUrl: '${_img}1535713875002-d1d0cf377fde?w=400&q=80',
            bio: 'Tamil Music Enthusiast • Super Admin',
            recentActivity: ['Uploaded "Naa Ready"', 'Featured "Anirudh Explosion"'],
          ),
        ),
        MockAccount(
          password: '123456',
          user: const PlatformUser(
            id: 'u2',
            name: 'Karthik Raja',
            email: 'karthik@gmail.com',
            role: UserRole.user,
            joinedDate: 'Feb 2026',
            totalStreams: 860,
            lastActive: '2 hours ago',
            avatarUrl: '${_img}1507003211169-0a1dd7228f2d?w=400&q=80',
            bio: 'Kuthu all day',
            recentActivity: ['Played "Arabic Kuthu"', 'Liked "Hukum"', 'Created playlist "Gym"'],
          ),
        ),
        MockAccount(
          password: '123456',
          user: const PlatformUser(
            id: 'u3',
            name: 'Priya Dharshini',
            email: 'priya@gmail.com',
            role: UserRole.moderator,
            joinedDate: 'Mar 2026',
            totalStreams: 2310,
            lastActive: 'Yesterday',
            avatarUrl: '${_img}1494790108377-be9c29b29330?w=400&q=80',
            bio: 'Melody lover',
            recentActivity: ['Reported "Badass" (broken audio)', 'Played "En Rojaa Neeye"'],
          ),
        ),
        MockAccount(
          password: '123456',
          user: const PlatformUser(
            id: 'u4',
            name: 'Arun Prakash',
            email: 'arun@gmail.com',
            role: UserRole.user,
            joinedDate: 'Apr 2026',
            totalStreams: 120,
            lastActive: '3 weeks ago',
            isSuspended: true,
            avatarUrl: '${_img}1500648767791-00dcc994a43e?w=400&q=80',
            recentActivity: ['Suspended for spam reports'],
          ),
        ),
      ];

  static List<UserReport> reports() => [
        UserReport(
          id: 'r1',
          songId: '4',
          songTitle: 'Badass',
          reportedBy: 'Priya Dharshini',
          type: 'Broken audio',
          message: 'Audio stops at 1:20 on mobile data.',
          createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        ),
        UserReport(
          id: 'r2',
          songId: '5',
          songTitle: 'Marakkuma Nenjam',
          reportedBy: 'Karthik Raja',
          type: 'Wrong lyrics',
          message: 'Second verse lyrics belong to a different song.',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        UserReport(
          id: 'r3',
          songId: '2',
          songTitle: 'Hukum - Thalaivar Alappara',
          reportedBy: 'Karthik Raja',
          type: 'Wrong metadata',
          message: 'Artist list is missing a singer.',
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
          status: ReportStatus.resolved,
        ),
      ];

  static List<ScanLog> scanLogs() => [
        ScanLog(
          id: 's1',
          songTitle: 'Naa Ready',
          scanType: 'Copyright fingerprint',
          result: ScanResult.passed,
          detail: 'Licensed: label agreement on file.',
          scannedAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
        ScanLog(
          id: 's2',
          songTitle: 'Badass',
          scanType: 'File integrity',
          result: ScanResult.flagged,
          detail: 'Bitrate drops below 96 kbps after 01:18.',
          scannedAt: DateTime.now().subtract(const Duration(hours: 6)),
        ),
        ScanLog(
          id: 's3',
          songTitle: 'Arabic Kuthu',
          scanType: 'Copyright fingerprint',
          result: ScanResult.passed,
          detail: 'Licensed: label agreement on file.',
          scannedAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
        ScanLog(
          id: 's4',
          songTitle: 'Unknown Remix (rejected)',
          scanType: 'Copyright fingerprint',
          result: ScanResult.failed,
          detail: '92% match with an unlicensed recording. Upload blocked.',
          scannedAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
      ];
}

class MockAccount {
  PlatformUser user;
  String password;
  MockAccount({required this.user, required this.password});
}
