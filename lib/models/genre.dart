class Genre {
  final String id;
  final String name;
  final int colorValue;

  /// Mood cards (Chill, Workout...) are shown beside genres in Browse.
  final bool isMood;

  /// For moods: the genres whose songs the mood plays.
  final List<String> includesGenres;

  const Genre({
    required this.id,
    required this.name,
    required this.colorValue,
    this.isMood = false,
    this.includesGenres = const [],
  });

  Genre copyWith({String? name, int? colorValue, bool? isMood, List<String>? includesGenres}) {
    return Genre(
      id: id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      isMood: isMood ?? this.isMood,
      includesGenres: includesGenres ?? this.includesGenres,
    );
  }
}
