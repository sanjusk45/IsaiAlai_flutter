/// What the listener picked in the 8D Studio panel.
class SpatialSettings {
  /// Orbit presets: seconds on each side (4 = 4 s left + 4 s right).
  static const Map<String, int> speeds = {'slow': 12, 'normal': 8, 'fast': 4};

  /// Heavy beats heard in both ears at once.
  static const List<String> punchLevels = ['off', 'soft', 'medium', 'heavy'];

  final String speed;
  final String punch;

  /// The singer stays in the middle; only the music orbits.
  final bool vocalCenter;

  /// The sound changes sides on the song's beat.
  final bool beatSync;

  /// The sound also moves in front of and behind the listener.
  final bool surround;

  const SpatialSettings({
    this.speed = 'normal',
    this.punch = 'medium',
    this.vocalCenter = false,
    this.beatSync = false,
    this.surround = false,
  });

  SpatialSettings copyWith({String? speed, String? punch, bool? vocalCenter, bool? beatSync, bool? surround}) =>
      SpatialSettings(
        speed: speed ?? this.speed,
        punch: punch ?? this.punch,
        vocalCenter: vocalCenter ?? this.vocalCenter,
        beatSync: beatSync ?? this.beatSync,
        surround: surround ?? this.surround,
      );

  Map<String, dynamic> toJson() => {
        'speed': speed,
        'punch': punch,
        'vocalCenter': vocalCenter,
        'beatSync': beatSync,
        'surround': surround,
      };

  factory SpatialSettings.fromJson(Map<String, dynamic> j) => SpatialSettings(
        speed: speeds.containsKey(j['speed']) ? j['speed'] as String : 'normal',
        punch: punchLevels.contains(j['punch']) ? j['punch'] as String : 'medium',
        vocalCenter: j['vocalCenter'] == true,
        beatSync: j['beatSync'] == true,
        surround: j['surround'] == true,
      );

  @override
  bool operator ==(Object other) =>
      other is SpatialSettings &&
      other.speed == speed &&
      other.punch == punch &&
      other.vocalCenter == vocalCenter &&
      other.beatSync == beatSync &&
      other.surround == surround;

  @override
  int get hashCode => Object.hash(speed, punch, vocalCenter, beatSync, surround);
}

/// One-tap 8D presets.
enum SpatialMood {
  kuthu('🔥', 'Kuthu', 'Fast · heavy punch', SpatialSettings(speed: 'fast', punch: 'heavy', beatSync: true)),
  melody('❤️', 'Melody', 'Slow · soft', SpatialSettings(speed: 'slow', punch: 'soft', vocalCenter: true)),
  sleep('😴', 'Sleep', 'Slow · no punch', SpatialSettings(speed: 'slow', punch: 'off', vocalCenter: true, surround: true));

  final String emoji;
  final String label;
  final String hint;
  final SpatialSettings settings;
  const SpatialMood(this.emoji, this.label, this.hint, this.settings);
}
