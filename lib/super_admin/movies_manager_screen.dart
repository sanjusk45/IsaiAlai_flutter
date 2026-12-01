import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/album.dart';
import '../models/artist.dart';
import '../models/movie.dart';
import '../models/song.dart';
import '../state/app_state.dart';
import '../user/widgets/cover_image.dart';
import 'admin_widgets.dart';
import '../theme/app_colors.dart';

const _castRoles = ['hero', 'heroine', 'villain', 'supporting', 'director', 'music_director', 'singer', 'lyricist', 'producer'];

String _castRoleLabel(String role) => CastMember(artistId: '', name: '', role: role).roleLabel;

String _errorText(Object e) => e.toString().replaceFirst('Exception: ', '').replaceFirst('Unsupported operation: ', '');

/// Studio > Movies: list, import from JioSaavn, add, edit and delete movies.
class MoviesManagerScreen extends StatefulWidget {
  const MoviesManagerScreen({super.key});

  @override
  State<MoviesManagerScreen> createState() => _MoviesManagerScreenState();
}

class _MoviesManagerScreenState extends State<MoviesManagerScreen> {
  List<Movie> _movies = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final movies = await context.read<AppState>().loadMovies(query: _query);
      if (mounted) setState(() => _movies = movies);
    } catch (e) {
      if (mounted) setState(() => _error = _errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch(String v) {
    _query = v.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _openEditor([String? movieId]) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => MovieEditorScreen(movieId: movieId)));
    if (mounted) _load();
  }

  Future<void> _import() async {
    final detail = await showDialog<MovieDetail>(context: context, builder: (_) => const _ImportMovieDialog());
    if (detail == null || !mounted) return;
    adminSnack(context, 'Imported "${detail.movie.title}" with ${detail.songs.length} songs');
    _openEditor(detail.movie.id);
  }

  Future<void> _delete(Movie m) async {
    if (!await confirmDelete(context, '"${m.title}"')) return;
    if (!mounted) return;
    try {
      await context.read<AppState>().deleteMovie(m.id);
      if (!mounted) return;
      adminSnack(context, 'Deleted "${m.title}"');
      _load();
    } catch (e) {
      if (mounted) adminSnack(context, _errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      title: 'Movies (${_movies.length})',
      onRefresh: _load,
      actions: [
        AdminActionButton(label: 'Import from JioSaavn', icon: Icons.download, onPressed: _import),
        AdminActionButton(label: 'Add movie', icon: Icons.add, onPressed: () => _openEditor()),
      ],
      children: [
        AdminSearchField(hint: 'Search movie, director, music director...', onChanged: _onSearch),
        const SizedBox(height: 12),
        if (_loading && _movies.isEmpty)
          const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: adminGreen)))
        else if (_error != null)
          Center(
            child: Column(children: [
              Text(_error!, style: TextStyle(color: Color(0xFFE53935))),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ]),
          )
        else if (_movies.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(
              child: Text(
                'No movies yet. Use "Import from JioSaavn" to add a movie with all its songs.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          )
        else
          ..._movies.map((m) => Card(
                color: adminCardColor,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  onTap: () => _openEditor(m.id),
                  leading: CoverImage(m.posterUrl, width: 44, height: 60, borderRadius: BorderRadius.circular(6), placeholderIcon: Icons.movie),
                  title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    [
                      if (m.releaseYear != null) '${m.releaseYear}',
                      if (m.musicDirectorName.isNotEmpty) m.musicDirectorName,
                      '${m.songCount} songs',
                      if (m.status == 'upcoming') 'Upcoming',
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete',
                    icon: Icon(Icons.delete_outline, color: Color(0xFFE53935)),
                    onPressed: () => _delete(m),
                  ),
                ),
              )),
      ],
    );
  }
}

/// Find a movie album on JioSaavn (by name, id or link) and import it.
class _ImportMovieDialog extends StatefulWidget {
  const _ImportMovieDialog();

  @override
  State<_ImportMovieDialog> createState() => _ImportMovieDialogState();
}

class _ImportMovieDialogState extends State<_ImportMovieDialog> {
  final _controller = TextEditingController();
  List<Album> _albums = [];
  bool _searching = false;
  String? _importingId;
  String _status = 'released';
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isLinkOrId {
    final t = _controller.text.trim();
    return t.contains('jiosaavn.com') || RegExp(r'^(saavn_)?\d+$').hasMatch(t);
  }

  Future<void> _search() async {
    final q = _controller.text.trim();
    if (q.isEmpty) return;
    if (_isLinkOrId) return _import(q);
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final r = await context.read<AppState>().searchRemote(q);
      if (mounted) {
        setState(() {
          _albums = r.albums.where((a) => a.id.startsWith('saavn_')).toList();
          if (_albums.isEmpty) _error = 'No JioSaavn albums found for "$q".';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = _errorText(e));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _import(String albumIdOrUrl) async {
    setState(() {
      _importingId = albumIdOrUrl;
      _error = null;
    });
    try {
      final d = await context.read<AppState>().importMovieFromSaavn(albumIdOrUrl, status: _status);
      if (mounted) Navigator.pop(context, d);
    } catch (e) {
      if (mounted) setState(() => _error = _errorText(e));
    } finally {
      if (mounted) setState(() => _importingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Import movie from JioSaavn'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Search the movie name, or paste a JioSaavn album link or id. The title, year, poster, music director and all songs are added.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              onSubmitted: (_) => _search(),
              decoration: adminInput('Movie name, album link or id').copyWith(
                suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _search),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: adminInput('Status'),
              items: const [
                DropdownMenuItem(value: 'released', child: Text('Released')),
                DropdownMenuItem(value: 'upcoming', child: Text('Upcoming')),
              ],
              onChanged: (v) => setState(() => _status = v ?? 'released'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: Color(0xFFE53935))),
            ],
            if (_searching) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: adminGreen))),
            if (_albums.isNotEmpty)
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView(
                    shrinkWrap: true,
                    children: _albums
                        .map((a) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CoverImage(a.coverUrl, width: 44, height: 44, borderRadius: BorderRadius.circular(6)),
                              title: Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(
                                [if (a.releaseYear > 0) '${a.releaseYear}', if (a.artist.isNotEmpty) a.artist].join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.textMuted),
                              ),
                              trailing: _importingId == a.id
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: adminGreen))
                                  : TextButton(
                                      onPressed: _importingId == null ? () => _import(a.id) : null,
                                      child: const Text('Import', style: TextStyle(color: adminGreen)),
                                    ),
                            ))
                        .toList(),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    );
  }
}

/// Add a new movie ([movieId] null) or edit one: details, cast and songs.
class MovieEditorScreen extends StatefulWidget {
  final String? movieId;
  const MovieEditorScreen({super.key, this.movieId});

  @override
  State<MovieEditorScreen> createState() => _MovieEditorScreenState();
}

class _MovieEditorScreenState extends State<MovieEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _year = TextEditingController();
  final _genre = TextEditingController();
  final _director = TextEditingController();
  final _musicDirector = TextEditingController();
  final _production = TextEditingController();
  final _poster = TextEditingController();
  final _runtime = TextEditingController();
  final _synopsis = TextEditingController();
  String _status = 'released';

  MovieDetail? _detail;
  bool _loading = false;
  bool _saving = false;

  String? get _id => _detail?.movie.id ?? widget.movieId;

  @override
  void initState() {
    super.initState();
    if (widget.movieId != null) _load();
  }

  @override
  void dispose() {
    for (final c in [_title, _year, _genre, _director, _musicDirector, _production, _poster, _runtime, _synopsis]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await context.read<AppState>().loadMovie(widget.movieId!);
      if (mounted && d != null) _show(d, fillForm: true);
    } catch (e) {
      if (mounted) adminSnack(context, _errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _show(MovieDetail d, {bool fillForm = false}) {
    setState(() {
      _detail = d;
      if (!fillForm) return;
      final m = d.movie;
      _title.text = m.title;
      _year.text = m.releaseYear?.toString() ?? '';
      _genre.text = m.genre;
      _director.text = m.directorName;
      _musicDirector.text = m.musicDirectorName;
      _production.text = m.productionHouse;
      _poster.text = m.posterUrl;
      _runtime.text = m.runtimeMinutes?.toString() ?? '';
      _synopsis.text = m.synopsis;
      _status = m.status.isEmpty ? 'released' : m.status;
    });
  }

  Map<String, dynamic> _fields() => {
        'title': _title.text.trim(),
        'release_year': int.tryParse(_year.text.trim()),
        'status': _status,
        'genre': _genre.text.trim(),
        'director_name': _director.text.trim(),
        'music_director_name': _musicDirector.text.trim(),
        'production_house': _production.text.trim(),
        'poster_url': _poster.text.trim(),
        'runtime_minutes': int.tryParse(_runtime.text.trim()),
        'synopsis': _synopsis.text.trim(),
      };

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final state = context.read<AppState>();
    try {
      final d = _id == null ? await state.createMovie(_fields()) : await state.updateMovie(_id!, _fields());
      if (!mounted) return;
      _show(d, fillForm: true);
      adminSnack(context, 'Saved "${d.movie.title}"');
    } catch (e) {
      if (mounted) adminSnack(context, _errorText(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _run(Future<MovieDetail> Function(AppState s) action, String done) async {
    try {
      final d = await action(context.read<AppState>());
      if (!mounted) return;
      _show(d);
      adminSnack(context, done);
    } catch (e) {
      if (mounted) adminSnack(context, _errorText(e));
    }
  }

  Future<void> _addCast() async {
    final picked = await showDialog<(Artist, String, String)>(context: context, builder: (_) => const _AddCastDialog());
    if (picked == null || !mounted) return;
    final (artist, role, character) = picked;
    await _run((s) => s.addMovieCast(_id!, artistId: artist.id, role: role, characterName: character), 'Added ${artist.name}');
  }

  Future<void> _addSong() async {
    final song = await showDialog<Song>(context: context, builder: (_) => const _AddSongDialog());
    if (song == null || !mounted) return;
    await _run((s) => s.addMovieSong(_id!, song), 'Added "${song.title}"');
  }

  Widget _field(TextEditingController c, String label, {int lines = 1, bool number = false, String? Function(String?)? validator}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          maxLines: lines,
          keyboardType: number ? TextInputType.number : null,
          decoration: adminInput(label),
          validator: validator,
        ),
      );

  Widget _row(List<Widget> children) => LayoutBuilder(
        builder: (ctx, box) => box.maxWidth < 560
            ? Column(children: children)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(child: children[i]),
                  ],
                ],
              ),
      );

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    final isNew = _id == null;
    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'Add movie' : (d?.movie.title ?? 'Edit movie'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: adminGreen))
          : Form(
              key: _formKey,
              child: AdminPage(
                title: 'Details',
                actions: [
                  _saving
                      ? const Padding(padding: EdgeInsets.all(8), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: adminGreen)))
                      : AdminActionButton(label: isNew ? 'Create movie' : 'Save', icon: Icons.save, onPressed: _save),
                ],
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ValueListenableBuilder(
                        valueListenable: _poster,
                        builder: (_, v, _x) => CoverImage(v.text.trim(), width: 110, height: 160, borderRadius: BorderRadius.circular(8), placeholderIcon: Icons.movie),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(children: [
                          _field(_title, 'Title *', validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the movie title' : null),
                          _row([
                            _field(_year, 'Release year', number: true, validator: (v) {
                              final t = v?.trim() ?? '';
                              if (t.isEmpty) return null;
                              final y = int.tryParse(t);
                              return (y == null || y < 1931 || y > 2100) ? 'Year 1931–2100' : null;
                            }),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: DropdownButtonFormField<String>(
                                initialValue: _status,
                                decoration: adminInput('Status'),
                                items: const [
                                  DropdownMenuItem(value: 'released', child: Text('Released')),
                                  DropdownMenuItem(value: 'upcoming', child: Text('Upcoming')),
                                ],
                                onChanged: (v) => _status = v ?? 'released',
                              ),
                            ),
                          ]),
                        ]),
                      ),
                    ],
                  ),
                  _row([_field(_director, 'Director'), _field(_musicDirector, 'Music director')]),
                  _row([_field(_genre, 'Genre (Action, Drama...)'), _field(_production, 'Production house')]),
                  _row([
                    _field(_poster, 'Poster image URL'),
                    _field(_runtime, 'Runtime (minutes)', number: true, validator: (v) {
                      final t = v?.trim() ?? '';
                      if (t.isEmpty) return null;
                      final n = int.tryParse(t);
                      return (n == null || n < 1 || n > 600) ? '1–600 minutes' : null;
                    }),
                  ]),
                  _field(_synopsis, 'Story / synopsis', lines: 3),
                  if (isNew)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('Create the movie first, then add its cast and songs.', style: TextStyle(color: AppColors.textMuted)),
                    )
                  else ...[
                    const Divider(color: AppColors.text12, height: 32),
                    _sectionHeader('Cast & crew (${d?.cast.length ?? 0})', 'Add person', Icons.person_add_alt, _addCast),
                    if (d == null || d.cast.isEmpty)
                      const Padding(padding: EdgeInsets.all(12), child: Text('No cast yet.', style: TextStyle(color: AppColors.textMuted))),
                    ...?d?.cast.map((c) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CoverImage(c.photoUrl, width: 40, height: 40, circle: true, placeholderIcon: Icons.person),
                          title: Text(c.name),
                          subtitle: Text(
                            c.characterName.isEmpty ? c.roleLabel : '${c.roleLabel} • as ${c.characterName}',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove',
                            icon: Icon(Icons.close, color: Color(0xFFE53935)),
                            onPressed: () => _run((s) => s.removeMovieCast(_id!, c.artistId, c.role), 'Removed ${c.name}'),
                          ),
                        )),
                    const Divider(color: AppColors.text12, height: 32),
                    _sectionHeader('Songs (${d?.songs.length ?? 0})', 'Add song', Icons.library_add, _addSong),
                    if (d == null || d.songs.isEmpty)
                      const Padding(padding: EdgeInsets.all(12), child: Text('No songs yet.', style: TextStyle(color: AppColors.textMuted))),
                    ...?d?.songs.asMap().entries.map((e) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CoverImage(e.value.coverUrl, width: 40, height: 40, borderRadius: BorderRadius.circular(4)),
                          title: Text('${e.key + 1}. ${e.value.title}', maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(e.value.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted)),
                          trailing: IconButton(
                            tooltip: 'Remove',
                            icon: Icon(Icons.close, color: Color(0xFFE53935)),
                            onPressed: () => _run((s) => s.removeMovieSong(_id!, e.value.id), 'Removed "${e.value.title}"'),
                          ),
                        )),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _sectionHeader(String title, String action, IconData icon, VoidCallback onPressed) => Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
          TextButton.icon(onPressed: onPressed, icon: Icon(icon, color: adminGreen, size: 18), label: Text(action, style: const TextStyle(color: adminGreen))),
        ],
      );
}

/// Pick a catalog artist (Artists & Genres), their role and character.
class _AddCastDialog extends StatefulWidget {
  const _AddCastDialog();

  @override
  State<_AddCastDialog> createState() => _AddCastDialogState();
}

class _AddCastDialogState extends State<_AddCastDialog> {
  String _query = '';
  Artist? _artist;
  String _role = 'hero';
  final _character = TextEditingController();

  @override
  void dispose() {
    _character.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final artists = context.watch<AppState>().artists;
    final q = _query.toLowerCase();
    final matches = artists.where((a) => q.isEmpty || a.name.toLowerCase().contains(q)).take(30).toList();
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Add cast or crew'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (artists.isEmpty)
              const Text(
                'No artists in the catalog yet. Add people in Artists & Genres first.',
                style: TextStyle(color: AppColors.textMuted),
              )
            else ...[
              TextField(onChanged: (v) => setState(() => _query = v.trim()), decoration: adminInput('Search artist')),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ListView(
                  shrinkWrap: true,
                  children: matches
                      .map((a) => ListTile(
                            dense: true,
                            selected: _artist?.id == a.id,
                            selectedColor: adminGreen,
                            leading: CoverImage(a.photoUrl, width: 32, height: 32, circle: true, placeholderIcon: Icons.person),
                            title: Text(a.name),
                            trailing: _artist?.id == a.id ? const Icon(Icons.check, color: adminGreen) : null,
                            onTap: () => setState(() => _artist = a),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _role,
                decoration: adminInput('Role'),
                items: [for (final r in _castRoles) DropdownMenuItem(value: r, child: Text(_castRoleLabel(r)))],
                onChanged: (v) => setState(() => _role = v ?? 'hero'),
              ),
              const SizedBox(height: 8),
              TextField(controller: _character, decoration: adminInput('Character name (optional)')),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: _artist == null ? null : () => Navigator.pop(context, (_artist!, _role, _character.text.trim())),
          child: const Text('Add', style: TextStyle(color: adminGreen)),
        ),
      ],
    );
  }
}

/// Search songs (uploads + JioSaavn) and pick one for the soundtrack.
class _AddSongDialog extends StatefulWidget {
  const _AddSongDialog();

  @override
  State<_AddSongDialog> createState() => _AddSongDialogState();
}

class _AddSongDialogState extends State<_AddSongDialog> {
  List<Song> _songs = [];
  bool _searching = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    final q = v.trim();
    if (q.length < 2) return;
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(q));
  }

  Future<void> _search(String q) async {
    final state = context.read<AppState>();
    setState(() => _searching = true);
    try {
      final local = state.search(q).songs;
      final remote = await state.searchRemote(q);
      final seen = <String>{};
      if (mounted) setState(() => _songs = [...local, ...remote.songs].where((s) => seen.add(s.id)).take(40).toList());
    } catch (e) {
      if (mounted) adminSnack(context, _errorText(e));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Add song'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(autofocus: true, onChanged: _onChanged, decoration: adminInput('Search song title or singer')),
            if (_searching) const LinearProgressIndicator(minHeight: 2, color: adminGreen),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView(
                shrinkWrap: true,
                children: _songs
                    .map((s) => ListTile(
                          dense: true,
                          leading: CoverImage(s.coverUrl, width: 36, height: 36, borderRadius: BorderRadius.circular(4)),
                          title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${s.artist} • ${s.album}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted)),
                          onTap: () => Navigator.pop(context, s),
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))],
    );
  }
}
