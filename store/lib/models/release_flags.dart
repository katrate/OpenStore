/// Platform release availability flags, as declared by the `release:` block
/// of a `<slug>.store.md` manifest.
///
/// The manifest uses `y`/`n` strings, while the backend API normalises them
/// to booleans — both shapes are accepted here.
class ReleaseFlags {
  const ReleaseFlags({
    this.android = false,
    this.ios = false,
    this.windows = false,
    this.macos = false,
    this.linux = false,
    this.linuxFormats = const <String>[],
  });

  /// Known platform identifiers, matching `Platform.operatingSystem`.
  static const List<String> platforms = <String>[
    'android',
    'ios',
    'windows',
    'macos',
    'linux',
  ];

  final bool android;
  final bool ios;
  final bool windows;
  final bool macos;
  final bool linux;

  /// Linux package formats (`deb`, `rpm`, `appimage`, `flatpak`, `snap`,
  /// `tar.gz`) — only meaningful when [linux] is `true`.
  final List<String> linuxFormats;

  const ReleaseFlags.none() : this();

  bool supports(String platform) => switch (platform) {
    'android' => android,
    'ios' => ios,
    'windows' => windows,
    'macos' => macos,
    'linux' => linux,
    _ => false,
  };

  /// True when at least one platform has a downloadable release.
  bool get hasAnyRelease =>
      android || ios || windows || macos || linux;

  List<String> get availablePlatforms => <String>[
    if (android) 'android',
    if (ios) 'ios',
    if (windows) 'windows',
    if (macos) 'macos',
    if (linux) 'linux',
  ];

  /// Parses `y`/`n`, `yes`/`no`, `true`/`false` or a boolean.
  static bool parseFlag(Object? value) {
    if (value is bool) return value;
    return switch (value?.toString().trim().toLowerCase()) {
      'y' || 'yes' || 'true' || '1' => true,
      _ => false,
    };
  }

  static List<String> _parseFormatList(Object? value) {
    if (value is! List) return const <String>[];
    return value
        .map((Object? e) => e.toString().trim().toLowerCase())
        .where((String e) => e.isNotEmpty)
        .toList(growable: false);
  }

  factory ReleaseFlags.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ReleaseFlags.none();
    final bool linux = parseFlag(json['linux']);
    return ReleaseFlags(
      android: parseFlag(json['android']),
      ios: parseFlag(json['ios']),
      windows: parseFlag(json['windows']),
      macos: parseFlag(json['mac'] ?? json['macos']),
      linux: linux,
      linuxFormats: linux ? _parseFormatList(json['linux_formats']) : const <String>[],
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'android': android,
    'ios': ios,
    'windows': windows,
    'mac': macos,
    'linux': linux,
    if (linux && linuxFormats.isNotEmpty) 'linux_formats': linuxFormats,
  };

  ReleaseFlags copyWith({
    bool? android,
    bool? ios,
    bool? windows,
    bool? macos,
    bool? linux,
    List<String>? linuxFormats,
  }) => ReleaseFlags(
    android: android ?? this.android,
    ios: ios ?? this.ios,
    windows: windows ?? this.windows,
    macos: macos ?? this.macos,
    linux: linux ?? this.linux,
    linuxFormats: linuxFormats ?? this.linuxFormats,
  );

  @override
  bool operator ==(Object other) =>
      other is ReleaseFlags &&
      other.android == android &&
      other.ios == ios &&
      other.windows == windows &&
      other.macos == macos &&
      other.linux == linux &&
      _listEquals(other.linuxFormats, linuxFormats);

  @override
  int get hashCode => Object.hash(
    android,
    ios,
    windows,
    macos,
    linux,
    Object.hashAll(linuxFormats),
  );

  @override
  String toString() =>
      'ReleaseFlags(${availablePlatforms.join(', ')})';

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
