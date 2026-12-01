class Artist {
  final String id;
  final String name;
  final String photoUrl;
  final String bio;
  final int monthlyListeners;

  const Artist({
    required this.id,
    required this.name,
    required this.photoUrl,
    this.bio = '',
    this.monthlyListeners = 0,
  });

  Artist copyWith({String? name, String? photoUrl, String? bio}) {
    return Artist(
      id: id,
      name: name ?? this.name,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      monthlyListeners: monthlyListeners,
    );
  }
}
