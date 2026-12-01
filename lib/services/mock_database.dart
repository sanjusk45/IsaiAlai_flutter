import '../models/album.dart';
import '../models/artist.dart';
import '../models/genre.dart';
import '../models/playlist.dart';
import '../models/report.dart';
import '../models/song.dart';
import 'mock_data.dart';

/// In-memory tables shared by the mock services, so an account created by
/// [MockAuthService] shows up in the admin user list of [MockMusicService].
/// Resets when the app restarts, like a fresh server.
class MockDatabase {
  MockDatabase._() {
    songs = MockSeed.songs();
    artists = MockSeed.artists();
    albums = MockSeed.albums();
    genres = MockSeed.genres();
    officialPlaylists = MockSeed.officialPlaylists(songs);
    accounts = MockSeed.accounts();
    reports = MockSeed.reports();
    scanLogs = MockSeed.scanLogs();
  }

  static final MockDatabase instance = MockDatabase._();

  late List<Song> songs;
  late List<Artist> artists;
  late List<Album> albums;
  late List<Genre> genres;
  late List<Playlist> officialPlaylists;
  late List<MockAccount> accounts;
  late List<UserReport> reports;
  late List<ScanLog> scanLogs;

  int streamsToday = 4210;
  int streamsThisMonth = 96400;

  /// Simulated network latency so loading states are exercised.
  static Future<void> latency([int ms = 250]) => Future.delayed(Duration(milliseconds: ms));

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();
}
