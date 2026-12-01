import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/artist.dart';
import '../models/genre.dart';
import '../state/app_state.dart';
import '../user/widgets/cover_image.dart';
import '../user/widgets/cover_picker_sheet.dart';
import 'admin_widgets.dart';
import '../theme/app_colors.dart';

const _palette = [
  0xFFE8115B, 0xFF1E3264, 0xFF8D67AB, 0xFFE1118C, 0xFF148A08,
  0xFF477D95, 0xFFBA5D07, 0xFF503750, 0xFFDC148C, 0xFFAF2896, 0xFF006450, 0xFF27856A,
];

class ArtistGenreManagerScreen extends StatelessWidget {
  const ArtistGenreManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return AdminPage(
      title: 'Artist & Genre Manager',
      onRefresh: state.loadCatalog,
      actions: [
        AdminActionButton(label: 'New Artist', icon: Icons.person_add_alt, onPressed: () => _editArtist(context, null)),
        AdminActionButton(label: 'New Genre / Mood', icon: Icons.category, onPressed: () => _editGenre(context, null)),
      ],
      children: [
        const Text('Genres & Moods', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: state.genres
              .map((g) => InputChip(
                    backgroundColor: Color(g.colorValue),
                    avatar: Icon(g.isMood ? Icons.mood : Icons.music_note, size: 16, color: AppColors.text),
                    label: Text('${g.name} (${state.songsForGenre(g).length})', style: const TextStyle(color: AppColors.text)),
                    onPressed: () => _editGenre(context, g),
                    onDeleted: () async {
                      if (await confirmDelete(context, '"${g.name}"')) state.deleteGenre(g.id);
                    },
                    deleteIconColor: AppColors.text70,
                  ))
              .toList(),
        ),
        const SizedBox(height: 24),
        Text('Artist Profiles (${state.artists.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...state.artists.map((a) => Card(
              color: adminCardColor,
              child: ListTile(
                leading: CoverImage(a.photoUrl, width: 45, height: 45, circle: true, placeholderIcon: Icons.person),
                title: Text(a.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(a.bio.isEmpty ? 'No bio' : a.bio, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editArtist(context, a)),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: Color(0xFFE53935)),
                      onPressed: () async {
                        if (await confirmDelete(context, 'artist "${a.name}"')) state.deleteArtist(a.id);
                      },
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Future<void> _editArtist(BuildContext context, Artist? artist) async {
    final state = context.read<AppState>();
    final name = TextEditingController(text: artist?.name ?? '');
    final bio = TextEditingController(text: artist?.bio ?? '');
    var photo = artist?.photoUrl ?? '';
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(artist == null ? 'New Artist' : 'Edit Artist'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () async {
                      final url = await showCoverPicker(ctx, choices: state.artists.map((a) => a.photoUrl).toList(), title: 'Artist Photo');
                      if (url != null) setLocal(() => photo = url);
                    },
                    child: CoverImage(photo, width: 96, height: 96, circle: true, placeholderIcon: Icons.add_a_photo_outlined),
                  ),
                  const Text('Tap to change photo', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Artist name'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  TextFormField(controller: bio, decoration: const InputDecoration(labelText: 'Bio'), minLines: 2, maxLines: 5),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => formKey.currentState!.validate() ? Navigator.pop(ctx, true) : null, child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved == true) {
      final updated = artist == null
          ? Artist(id: 'a${DateTime.now().millisecondsSinceEpoch}', name: name.text.trim(), photoUrl: photo, bio: bio.text.trim())
          : artist.copyWith(name: name.text.trim(), photoUrl: photo, bio: bio.text.trim());
      await state.saveArtist(updated);
      if (context.mounted) adminSnack(context, 'Artist saved');
    }
  }

  Future<void> _editGenre(BuildContext context, Genre? genre) async {
    final state = context.read<AppState>();
    final name = TextEditingController(text: genre?.name ?? '');
    var color = genre?.colorValue ?? _palette.first;
    var isMood = genre?.isMood ?? false;
    final includes = <String>{...?genre?.includesGenres};
    final baseGenres = state.genres.where((g) => !g.isMood && g.id != genre?.id).map((g) => g.name).toList();
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(genre == null ? 'New Category' : 'Edit Category'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: ListView(
                shrinkWrap: true,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mood card'),
                    subtitle: const Text('Moods group songs from other genres'),
                    value: isMood,
                    onChanged: (v) => setLocal(() => isMood = v),
                  ),
                  const SizedBox(height: 8),
                  const Text('Card colour'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _palette
                        .map((c) => GestureDetector(
                              onTap: () => setLocal(() => color = c),
                              child: CircleAvatar(
                                radius: 16,
                                backgroundColor: Color(c),
                                child: c == color ? const Icon(Icons.check, size: 16, color: AppColors.text) : null,
                              ),
                            ))
                        .toList(),
                  ),
                  if (isMood) ...[
                    const SizedBox(height: 12),
                    const Text('Includes songs from'),
                    ...baseGenres.map((g) => CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(g),
                          value: includes.contains(g),
                          onChanged: (v) => setLocal(() => v == true ? includes.add(g) : includes.remove(g)),
                        )),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => formKey.currentState!.validate() ? Navigator.pop(ctx, true) : null, child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved == true) {
      final g = Genre(
        id: genre?.id ?? 'g${DateTime.now().millisecondsSinceEpoch}',
        name: name.text.trim(),
        colorValue: color,
        isMood: isMood,
        includesGenres: isMood ? includes.toList() : const [],
      );
      await state.saveGenre(g);
      if (context.mounted) adminSnack(context, 'Category saved');
    }
  }
}
