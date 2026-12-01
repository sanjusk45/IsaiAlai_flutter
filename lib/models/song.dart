class Song {
  final String id;
  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final String coverUrl;
  final String genre;
  final String audioUrl;
  final String source;
  final String lyrics;
  final int playCount;
  final double fileSizeMb;

  Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.coverUrl,
    required this.genre,
    this.audioUrl = 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    this.source = 'Mock Tamil',
    this.lyrics = '',
    this.playCount = 0,
    this.fileSizeMb = 8.0,
  });

  Song copyWith({
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    String? coverUrl,
    String? genre,
    String? audioUrl,
    String? lyrics,
    int? playCount,
    double? fileSizeMb,
  }) {
    return Song(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      duration: duration ?? this.duration,
      coverUrl: coverUrl ?? this.coverUrl,
      genre: genre ?? this.genre,
      audioUrl: audioUrl ?? this.audioUrl,
      source: source,
      lyrics: lyrics ?? this.lyrics,
      playCount: playCount ?? this.playCount,
      fileSizeMb: fileSizeMb ?? this.fileSizeMb,
    );
  }

  // Songs are compared by id so a copy (e.g. after an admin edit) still matches
  // the instance held in queues and playlists.
  @override
  bool operator ==(Object other) => other is Song && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
