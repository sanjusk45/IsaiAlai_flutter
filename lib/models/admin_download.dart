import 'spatial_settings.dart';

/// The two kinds of file the admin Download Gallery makes.
enum DownloadMode {
  normal('Normal'),
  spatial8d('8D');

  final String label;
  const DownloadMode(this.label);

  /// The value the server's /api/audio/download expects.
  String get apiValue => this == DownloadMode.normal ? 'normal' : '8d';
}

/// One MP3 saved by the admin Download Gallery in Download/IsaiAlai.
class AdminDownload {
  final String id;
  final String songId;
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final DownloadMode mode;

  /// The 8D options the file was made with (null for normal files).
  final SpatialSettings? effects;

  /// content:// address of the file on the phone.
  final String uri;
  final String fileName;
  final int bytes;
  final DateTime savedAt;

  const AdminDownload({
    required this.id,
    required this.songId,
    required this.title,
    required this.artist,
    required this.album,
    required this.coverUrl,
    required this.mode,
    required this.effects,
    required this.uri,
    required this.fileName,
    required this.bytes,
    required this.savedAt,
  });

  String get sizeLabel => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  Map<String, dynamic> toJson() => {
        'id': id,
        'songId': songId,
        'title': title,
        'artist': artist,
        'album': album,
        'coverUrl': coverUrl,
        'mode': mode.name,
        'effects': effects?.toJson(),
        'uri': uri,
        'fileName': fileName,
        'bytes': bytes,
        'savedAt': savedAt.toIso8601String(),
      };

  factory AdminDownload.fromJson(Map<String, dynamic> j) => AdminDownload(
        id: j['id'] as String,
        songId: j['songId'] as String? ?? '',
        title: j['title'] as String? ?? '',
        artist: j['artist'] as String? ?? '',
        album: j['album'] as String? ?? '',
        coverUrl: j['coverUrl'] as String? ?? '',
        mode: j['mode'] == DownloadMode.spatial8d.name ? DownloadMode.spatial8d : DownloadMode.normal,
        effects: j['effects'] is Map ? SpatialSettings.fromJson(Map<String, dynamic>.from(j['effects'] as Map)) : null,
        uri: j['uri'] as String,
        fileName: j['fileName'] as String? ?? '',
        bytes: (j['bytes'] as num?)?.toInt() ?? 0,
        savedAt: DateTime.tryParse(j['savedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Short description of 8D options, e.g. "Fast · Heavy punch · Beat sync".
String describeEffects(SpatialSettings s) => [
      '${s.speed[0].toUpperCase()}${s.speed.substring(1)} orbit',
      if (s.punch != 'off') '${s.punch[0].toUpperCase()}${s.punch.substring(1)} punch',
      if (s.vocalCenter) 'Voice centre',
      if (s.beatSync) 'Beat sync',
      if (s.surround) '360',
    ].join(' · ');
