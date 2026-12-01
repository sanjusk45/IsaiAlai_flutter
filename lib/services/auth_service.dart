import 'package:shared_preferences/shared_preferences.dart';

import '../models/platform_user.dart';
import '../models/user_role.dart';
import 'mock_data.dart';
import 'mock_database.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

/// Sign-in, sign-up and session restore. Implement against your auth backend.
abstract class AuthService {
  Future<PlatformUser> login(String email, String password);

  Future<PlatformUser> signUp({required String name, required String phone, required String email, required String password});
  Future<void> sendPasswordReset(String email);

  /// The signed-in user from a previous launch, or null.
  Future<PlatformUser?> restoreSession();
  Future<void> logout();

  Future<PlatformUser> updateProfile(String userId, {required String name, required String bio, required String avatarUrl});
}

class MockAuthService implements AuthService {
  static const _sessionKey = 'session_user_id';
  final MockDatabase _db = MockDatabase.instance;

  MockAccount? _find(String email) {
    final e = email.trim().toLowerCase();
    for (final a in _db.accounts) {
      if (a.user.email.toLowerCase() == e) return a;
    }
    return null;
  }

  Future<void> _saveSession(String? userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (userId == null) {
        await prefs.remove(_sessionKey);
      } else {
        await prefs.setString(_sessionKey, userId);
      }
    } catch (_) {
      // Storage unavailable (e.g. private browsing): session lasts for this run only.
    }
  }

  void _checkAllowed(PlatformUser u) {
    if (u.isBanned) throw AuthException('This account has been banned.');
    if (u.isSuspended) throw AuthException('This account is suspended. Contact support.');
  }

  @override
  Future<PlatformUser> login(String email, String password) async {
    await MockDatabase.latency(500);
    final acc = _find(email);
    if (acc == null || acc.password != password) {
      throw AuthException('Incorrect email or password.');
    }
    _checkAllowed(acc.user);
    acc.user = acc.user.copyWith(lastActive: 'Just now');
    await _saveSession(acc.user.id);
    return acc.user;
  }


  @override
  Future<PlatformUser> signUp({required String name, required String phone, required String email, required String password}) async {
    await MockDatabase.latency(500);
    if (_find(email) != null) throw AuthException('An account with this email already exists.');
    final now = DateTime.now();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final user = PlatformUser(
      id: 'u${MockDatabase.newId()}',
      name: name.trim(),
      email: email.trim(),
      role: UserRole.user,
      joinedDate: '${months[now.month - 1]} ${now.year}',
      lastActive: 'Just now',
      avatarUrl: MockSeed.defaultAvatar,
      bio: 'Tamil music fan',
      recentActivity: const ['Joined SoundWave'],
    );
    _db.accounts.add(MockAccount(user: user, password: password));
    return user;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await MockDatabase.latency(500);
    // Do not reveal whether the email exists; a real backend would email a link.
  }

  @override
  Future<PlatformUser?> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_sessionKey);
      if (id == null) return null;
      for (final a in _db.accounts) {
        if (a.user.id == id) {
          if (!a.user.canLogin) {
            await _saveSession(null);
            return null;
          }
          return a.user;
        }
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> logout() => _saveSession(null);

  @override
  Future<PlatformUser> updateProfile(String userId, {required String name, required String bio, required String avatarUrl}) async {
    await MockDatabase.latency();
    for (final a in _db.accounts) {
      if (a.user.id == userId) {
        a.user = a.user.copyWith(name: name, bio: bio, avatarUrl: avatarUrl);
        return a.user;
      }
    }
    throw AuthException('Account not found.');
  }
}
