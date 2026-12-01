class Album {
  final String id;
  final String title;
  final String artist;
  final String coverUrl;
  final int releaseYear;
  final String label;

  const Album({
    required this.id,
    required this.title,
    required this.artist,
    required this.coverUrl,
    required this.releaseYear,
    this.label = '',
  });

  Album copyWith({String? title, String? artist, String? coverUrl, int? releaseYear, String? label}) {
    return Album(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      coverUrl: coverUrl ?? this.coverUrl,
      releaseYear: releaseYear ?? this.releaseYear,
      label: label ?? this.label,
    );
  }
}
