import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/glass.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';
import 'widgets/cover_image.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.profile;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: GlowBackground(
        child: SafeArea(
          child: ListView(
            // Room at the bottom so Log Out stays above the mini player.
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 260),
            children: [
              Glass(
                radius: 28,
                tint: AppColors.glassStrong,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.progressGradient),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
                        child: CoverImage(profile?.avatarUrl ?? '', width: 96, height: 96, circle: true, placeholderIcon: Icons.person),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(profile?.name ?? 'User', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
                    if ((profile?.bio ?? '').isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(profile!.bio, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
                    ],
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.accent,
                        side: const BorderSide(color: AppColors.accent),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      ),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _stat(Icons.queue_music_rounded, const Color(0xFF7C4DFF), '${state.playlists.length}', 'Playlists'),
                  const SizedBox(width: 12),
                  _stat(Icons.favorite_rounded, AppColors.hot, '${state.likedSongIds.length}', 'Liked Songs'),
                  const SizedBox(width: 12),
                  _stat(Icons.person_add_alt_1_rounded, AppColors.accent, '${state.followedArtists.length}', 'Following'),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.hot,
                    foregroundColor: AppColors.onAccent,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  onPressed: () async {
                    await state.logout();
                    if (context.mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(IconData icon, Color color, String value, String label) => Expanded(
        child: Glass(
          radius: 20,
          tint: AppColors.glassStrong,
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
              Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ],
          ),
        ),
      );
}
