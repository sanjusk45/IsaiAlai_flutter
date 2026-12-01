import '../../models/platform_user.dart';
import '../auth_service.dart';
import 'api_client.dart';
import 'mappers.dart';

/// Sign-in through the SoundWave API: access + refresh tokens are saved on the
/// device and refreshed automatically by [ApiClient].
class ApiAuthService implements AuthService {
  ApiAuthService([ApiClient? client]) : _api = client ?? ApiClient.instance;

  final ApiClient _api;

  Future<T> _wrap<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
  }

  Future<PlatformUser> _signIn(String path, String login, String password) => _wrap(() async {
        final body = await _api.postForm(path, {'username': login.trim(), 'password': password}) as Map<String, dynamic>;
        await _api.saveTokens(body['access_token'] as String, body['refresh_token'] as String);
        return ApiMap.user(Map<String, dynamic>.from(body['user'] as Map));
      });

  /// One login for users and Super Admins; ``login`` is an email or phone.
  @override
  Future<PlatformUser> login(String email, String password) => _signIn('/api/auth/token', email, password);


  @override
  Future<PlatformUser> signUp({required String name, required String phone, required String email, required String password}) =>
      _wrap(() async => ApiMap.user(Map<String, dynamic>.from(await _api.post('/api/auth/register', body: {
            'name': name.trim(),
            'phone': phone.trim(),
            'email': email.trim(),
            'password': password,
          }) as Map)));

  @override
  Future<void> sendPasswordReset(String email) =>
      _wrap(() => _api.post('/api/auth/forgot-password', body: {'email': email.trim()}));

  @override
  Future<PlatformUser?> restoreSession() async {
    if (!await _api.hasSavedSession()) return null;
    try {
      return ApiMap.user(Map<String, dynamic>.from(await _api.get('/api/auth/me') as Map));
    } on ApiException catch (e) {
      // Expired / revoked / banned: forget the tokens. Network errors keep them.
      if (e.statusCode == 401 || e.statusCode == 403) await _api.clearTokens();
      return null;
    }
  }

  @override
  Future<void> logout() async {
    final refresh = _api.refreshToken;
    if (refresh != null) {
      try {
        await _api.post('/api/auth/logout', body: {'refresh_token': refresh});
      } catch (_) {
        // Logging out locally still works when offline.
      }
    }
    await _api.clearTokens();
  }

  @override
  Future<PlatformUser> updateProfile(String userId, {required String name, required String bio, required String avatarUrl}) =>
      _wrap(() async => ApiMap.user(Map<String, dynamic>.from(
          await _api.patch('/api/auth/me', body: {'name': name, 'bio': bio, 'avatar_url': avatarUrl}) as Map)));
}
