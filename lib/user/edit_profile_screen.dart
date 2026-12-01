import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'widgets/cover_image.dart';
import 'widgets/cover_picker_sheet.dart';
import '../theme/app_colors.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _bioController;
  String _avatarUrl = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppState>().profile;
    _nameController = TextEditingController(text: profile?.name ?? '');
    _bioController = TextEditingController(text: profile?.bio ?? '');
    _avatarUrl = profile?.avatarUrl ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _changeAvatar() async {
    final state = context.read<AppState>();
    final choices = state.artists.map((a) => a.photoUrl).toList();
    final url = await showCoverPicker(context, choices: choices, title: 'Choose Avatar');
    if (url != null) setState(() => _avatarUrl = url);
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Username cannot be empty')));
      return;
    }
    setState(() => _saving = true);
    await context.read<AppState>().updateProfile(name: name, bio: _bioController.text.trim(), avatarUrl: _avatarUrl);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          Center(
            child: GestureDetector(
              onTap: _changeAvatar,
              child: Stack(
                children: [
                  CoverImage(_avatarUrl, width: 100, height: 100, circle: true, placeholderIcon: Icons.person),
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(radius: 16, backgroundColor: AppColors.accent, child: Icon(Icons.camera_alt, size: 16, color: Colors.black)),
                  ),
                ],
              ),
            ),
          ),
          TextButton(onPressed: _changeAvatar, child: const Text('Change photo')),
          const SizedBox(height: 8),
          TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Username')),
          const SizedBox(height: 16),
          TextField(controller: _bioController, decoration: const InputDecoration(labelText: 'Bio')),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save Changes'),
          ),
        ],
      ),
    );
  }
}
