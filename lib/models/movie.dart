import 'song.dart';

class CastMember {
  final String artistId;
  final String name;
  final String photoUrl;
  final String role; // hero, heroine, villain, director, music_director, singer, lyricist...
  final String characterName;

  const CastMember({
    required this.artistId,
    required this.name,
    required this.role,
    this.photoUrl = '',
    this.characterName = '',
  });

  String get roleLabel => switch (role) {
        'music_director' => 'Music Director',
        'hero' => 'Hero',
        'heroine' => 'Heroine',
        'villain' => 'Villain',
        'supporting' => 'Supporting',
        'director' => 'Director',
        'singer' => 'Singer',
        'lyricist' => 'Lyricist',
        'producer' => 'Producer',
        _ => role,
      };
}

class Movie {
  final String id;
  final String title;
  final int? releaseYear;
  final String language;
  final String genre;
  final String status; // released | upcoming
  final String directorName;
  final String musicDirectorName;
  final String productionHouse;
  final String posterUrl;
  final String synopsis;
  final int? runtimeMinutes;
  final List<String> heroes;
  final int songCount;

  const Movie({
    required this.id,
    required this.title,
    this.releaseYear,
    this.language = 'tamil',
    this.genre = '',
    this.status = 'released',
    this.directorName = '',
    this.musicDirectorName = '',
    this.productionHouse = '',
    this.posterUrl = '',
    this.synopsis = '',
    this.runtimeMinutes,
    this.heroes = const [],
    this.songCount = 0,
  });
}

class MovieDetail {
  final Movie movie;
  final List<CastMember> cast;
  final List<Song> songs;
  const MovieDetail(this.movie, this.cast, this.songs);
}
