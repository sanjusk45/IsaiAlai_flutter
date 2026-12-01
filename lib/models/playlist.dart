import 'song.dart';

class Playlist {
  final String id;
  String title;
  String coverUrl;
  String description;
  final List<Song> songs;

  /// Curated by the platform (admin) rather than created by a user.
  final bool isOfficial;

  /// Pinned by an admin to the user Home screen.
  bool isFeatured;

  Playlist({
    required this.id,
    required this.title,
    required this.coverUrl,
    required this.songs,
    this.description = '',
    this.isOfficial = false,
    this.isFeatured = false,
  });
}
