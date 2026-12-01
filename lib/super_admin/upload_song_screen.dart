import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../state/app_state.dart';
import '../user/widgets/cover_image.dart';
import '../user/widgets/cover_picker_sheet.dart';
import '../user/widgets/image_picker_helper.dart';
import 'admin_widgets.dart';
import '../theme/app_colors.dart';

/// Upload a new track, or edit one when [existing] is given.
class UploadSongScreen extends StatefulWidget {
  final Song? existing;
  const UploadSongScreen({super.key, this.existing});

  @override
  State<UploadSongScreen> createState() => _UploadSongScreenState();
}

class _UploadSongScreenState extends State<UploadSongScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(text: widget.existing?.title ?? '');
  late final _artistController = TextEditingController(text: widget.existing?.artist ?? '');
  late final _albumController = TextEditingController(text: widget.existing?.album ?? '');
  late final _durationController = TextEditingController(text: _fmt(widget.existing?.duration ?? const Duration(minutes: 3, seconds: 45)));
  late final _lyricsController = TextEditingController(text: widget.existing?.lyrics ?? '');
  late final _audioUrlController = TextEditingController(text: widget.existing?.audioUrl ?? '');
  final _artistFocus = FocusNode();
  final _albumFocus = FocusNode();
  late String _coverUrl = widget.existing?.coverUrl ?? '';
  String? _genre;
  String? _audioFileName;
  double _fileSizeMb = 0;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  static String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _genre = widget.existing?.genre;
    _fileSizeMb = widget.existing?.fileSizeMb ?? 0;
  }

  @override
  void dispose() {
    for (final c in [_titleController, _artistController, _albumController, _durationController, _lyricsController, _audioUrlController]) {
      c.dispose();
    }
    _artistFocus.dispose();
    _albumFocus.dispose();
    super.dispose();
  }

  Duration? _parseDuration(String v) {
    final parts = v.trim().split(':');
    if (parts.length != 2) return null;
    final m = int.tryParse(parts[0]);
    final s = int.tryParse(parts[1]);
    if (m == null || s == null || s > 59) return null;
    return Duration(minutes: m, seconds: s);
  }

  Future<void> _pickAudio() async {
    final picked = await pickAudio();
    if (picked == null) return;
    setState(() {
      _audioUrlController.text = picked.uri;
      _audioFileName = picked.name;
      _fileSizeMb = picked.sizeMb;
      if (_titleController.text.isEmpty) {
        _titleController.text = picked.name.replaceAll(RegExp(r'\.[^.]+$'), '');
      }
    });
  }

  Future<void> _pickCover() async {
    final state = context.read<AppState>();
    final choices = {...state.albums.map((a) => a.coverUrl), ...state.allSongs.map((s) => s.coverUrl)}.toList();
    final url = await showCoverPicker(context, choices: choices, title: 'Cover Image');
    if (url != null) setState(() => _coverUrl = url);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_coverUrl.isEmpty) {
      adminSnack(context, 'Choose a cover image');
      return;
    }
    setState(() => _saving = true);
    final state = context.read<AppState>();
    final base = widget.existing;
    final song = Song(
      id: base?.id ?? 's${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text.trim(),
      artist: _artistController.text.trim(),
      album: _albumController.text.trim().isEmpty ? 'Tamil Single' : _albumController.text.trim(),
      duration: _parseDuration(_durationController.text)!,
      coverUrl: _coverUrl,
      genre: _genre!,
      audioUrl: _audioUrlController.text.trim(),
      source: base?.source ?? 'Admin Upload',
      lyrics: _lyricsController.text,
      playCount: base?.playCount ?? 0,
      fileSizeMb: _fileSizeMb > 0 ? _fileSizeMb : 8.0,
    );
    await state.saveTrack(song);
    if (!mounted) return;
    adminSnack(context, _isEdit ? '"${song.title}" updated' : '"${song.title}" uploaded and scanned');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final genreNames = state.genres.where((g) => !g.isMood).map((g) => g.name).toList();
    if (_genre != null && !genreNames.contains(_genre)) genreNames.add(_genre!);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Track' : 'Upload New Track')),
      body: Form(
        key: _formKey,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ---- Audio file ----
                Card(
                  color: adminCardColor,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Audio File', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _pickAudio,
                          icon: const Icon(Icons.audio_file_outlined),
                          label: Text(_audioFileName ?? 'Choose audio file (MP3, M4A, WAV)'),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _audioUrlController,
                          decoration: adminInput('…or paste audio URL'),
                          maxLines: 1,
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Choose an audio file or enter a URL' : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // ---- Cover ----
                Row(
                  children: [
                    GestureDetector(
                      onTap: _pickCover,
                      child: CoverImage(_coverUrl, width: 96, height: 96, borderRadius: BorderRadius.circular(8), placeholderIcon: Icons.add_photo_alternate_outlined),
                    ),
                    const SizedBox(width: 16),
                    OutlinedButton.icon(onPressed: _pickCover, icon: const Icon(Icons.image_outlined), label: const Text('Cover Image')),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  decoration: adminInput('Track Title'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
                ),
                const SizedBox(height: 12),
                _SuggestField(
                  controller: _artistController,
                  focusNode: _artistFocus,
                  label: 'Artist / Composer',
                  suggestions: state.artists.map((a) => a.name).toList(),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the artist' : null,
                ),
                const SizedBox(height: 12),
                _SuggestField(
                  controller: _albumController,
                  focusNode: _albumFocus,
                  label: 'Movie / Album',
                  suggestions: state.albums.map((a) => a.title).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: _genre,
                        dropdownColor: adminCardColor,
                        decoration: adminInput('Genre'),
                        items: genreNames.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                        onChanged: (v) => setState(() => _genre = v),
                        validator: (v) => v == null ? 'Pick a genre' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _durationController,
                        decoration: adminInput('Length (m:ss)'),
                        validator: (v) => _parseDuration(v ?? '') == null ? 'e.g. 3:45' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _lyricsController,
                  decoration: adminInput('Lyrics (optional, one line per row)'),
                  minLines: 3,
                  maxLines: 8,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: adminGreen, padding: const EdgeInsets.symmetric(vertical: 14)),
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onAccent))
                      : Icon(_isEdit ? Icons.save : Icons.upload, color: AppColors.onAccent),
                  label: Text(_isEdit ? 'Save Changes' : 'Upload Track',
                      style: const TextStyle(color: AppColors.onAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Text field with dropdown suggestions; free text is still allowed.
class _SuggestField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final List<String> suggestions;
  final FormFieldValidator<String>? validator;

  const _SuggestField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.suggestions,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: controller,
      focusNode: focusNode,
      optionsBuilder: (v) {
        final q = v.text.toLowerCase();
        if (q.isEmpty) return const Iterable<String>.empty();
        return suggestions.where((s) => s.toLowerCase().contains(q) && s.toLowerCase() != q);
      },
      fieldViewBuilder: (ctx, c, f, onSubmit) =>
          TextFormField(controller: c, focusNode: f, decoration: adminInput(label), validator: validator),
      optionsViewBuilder: (ctx, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          color: AppColors.surface,
          elevation: 4,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220, maxWidth: 480),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: options.map((o) => ListTile(title: Text(o), onTap: () => onSelected(o))).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
