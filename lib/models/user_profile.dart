import 'user_role.dart';

class UserProfile {
  final String id;
  final String name;
  final String email;
  final String avatarUrl;
  final String bio;
  final UserRole role;

  UserProfile({
    this.id = '',
    required this.name,
    required this.email,
    required this.avatarUrl,
    required this.bio,
    this.role = UserRole.user,
  });

  UserProfile copyWith({String? name, String? avatarUrl, String? bio}) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      email: email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      role: role,
    );
  }
}
