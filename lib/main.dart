import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'theme/app_theme.dart';
import 'state/app_state.dart';
import 'services/auth_service.dart';
import 'services/library_storage.dart';
import 'services/music_service.dart';
import 'services/api/api_auth_service.dart';
import 'services/api/api_client.dart';
import 'services/api/api_library_storage.dart';
import 'services/api/api_music_service.dart';
import 'config/app_config.dart';
import 'auth/splash_screen.dart';
import 'auth/login_screen.dart';
import 'auth/signup_screen.dart';
import 'auth/forgot_password_screen.dart';
import 'navigation/main_navigation_wrapper.dart';
import 'super_admin/admin_studio_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.soundwave.tamil.audio',
      androidNotificationChannelName: 'Music Playback',
      androidNotificationOngoing: true,
    );
  } catch (e) {
    debugPrint('Background audio init skipped: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          // Real API by default; --dart-define=USE_MOCK=true for offline demo data.
          create: (_) {
            if (AppConfig.useMock) {
              return AppState(
                musicService: MockMusicService(),
                authService: MockAuthService(),
                libraryStorage: SharedPrefsLibraryStorage(),
              );
            }
            final state = AppState(
              musicService: ApiMusicService(),
              authService: ApiAuthService(),
              libraryStorage: ApiLibraryStorage(),
            );
            ApiClient.instance.onSessionExpired = state.handleSessionExpired;
            return state;
          },
        ),
      ],
      child: const SoundWaveApp(),
    ),
  );
}

class SoundWaveApp extends StatelessWidget {
  const SoundWaveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IsaiAlai • இசையலை',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: '/splash',
      routes: {
        '/splash': (_) => const SplashScreen(),
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignUpScreen(),
        '/forgot-password': (_) => const ForgotPasswordScreen(),
        '/main': (_) => const SessionGate(child: MainNavigationWrapper()),
        '/admin': (_) => const SessionGate(adminOnly: true, child: AdminStudioScreen(standalone: true)),
      },
    );
  }
}

/// Protects routes that need a signed-in user (or a Super Admin). On web a
/// user can open `/#/admin` directly, so the gate also runs startup itself.
class SessionGate extends StatefulWidget {
  final Widget child;
  final bool adminOnly;
  const SessionGate({super.key, required this.child, this.adminOnly = false});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AppState>().bootstrap());
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.isBootstrapped) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.accent)));
    }
    if (!state.isLoggedIn) return const LoginScreen();
    // Studio is for Super Admins only; other accounts get the normal app.
    if (widget.adminOnly && !state.isAdminAccount) return const MainNavigationWrapper();
    return widget.child;
  }
}
