import 'user_role.dart';

class PlatformUser {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String joinedDate;
  final bool isBanned;
  final bool isSuspended;
  final String lastActive;
  final int totalStreams;
  final List<String> recentActivity;
  final String avatarUrl;
  final String bio;

  const PlatformUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.joinedDate,
    this.isBanned = false,
    this.isSuspended = false,
    this.lastActive = 'Today',
    this.totalStreams = 0,
    this.recentActivity = const [],
    this.avatarUrl = '',
    this.bio = '',
  });

  bool get canLogin => !isBanned && !isSuspended;

  PlatformUser copyWith({
    String? name,
    UserRole? role,
    bool? isBanned,
    bool? isSuspended,
    String? lastActive,
    int? totalStreams,
    List<String>? recentActivity,
    String? avatarUrl,
    String? bio,
  }) {
    return PlatformUser(
      id: id,
      name: name ?? this.name,
      email: email,
      role: role ?? this.role,
      joinedDate: joinedDate,
      isBanned: isBanned ?? this.isBanned,
      isSuspended: isSuspended ?? this.isSuspended,
      lastActive: lastActive ?? this.lastActive,
      totalStreams: totalStreams ?? this.totalStreams,
      recentActivity: recentActivity ?? this.recentActivity,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
    );
  }
}
