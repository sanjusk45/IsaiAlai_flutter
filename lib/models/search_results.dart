import 'album.dart';
import 'artist.dart';
import 'song.dart';

class SearchResults {
  final List<Song> songs;
  final List<Artist> artists;
  final List<Album> albums;
  const SearchResults(this.songs, this.artists, this.albums);
  bool get isEmpty => songs.isEmpty && artists.isEmpty && albums.isEmpty;
}

/// An artist page loaded from the server (works for JioSaavn artists too).
class ArtistPage {
  final Artist artist;
  final List<Song> songs;
  final List<Album> albums;
  const ArtistPage(this.artist, this.songs, this.albums);
}

/// A full album (e.g. a movie soundtrack) with its songs.
class AlbumPage {
  final Album album;
  final List<Song> songs;
  const AlbumPage(this.album, this.songs);
}
