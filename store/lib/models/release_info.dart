/// A single downloadable release for one platform.
///
/// Produced by `GET /api/v1/items/:id` ("releases per platform") and by the
/// `release:` block of a manifest. The `platform` field always matches
/// `Platform.operatingSystem` naming (`android`, `ios`, `windows`, `macos`,
/// `linux`).
class ReleaseInfo {
  const ReleaseInfo({
    required this.platform,
    required this.version,
    this.name,
    this.url,
    this.publishedAt,
    this.size,
    this.format,
    this.changelog,
  });

  final String platform;
  final String version;

  /// Human readable asset name, e.g. `Setup-1.4.0.exe`.
  final String? name;

  /// Direct download URL (release asset or source archive).
  final String? url;

  /// ISO-8601 timestamp of the release.
  final String? publishedAt;

  /// Human readable size, e.g. `12.4 MB`.
  final String? size;

  /// Linux package format (`deb`, `rpm`, …) when applicable.
  final String? format;

  /// Release notes for this specific platform asset.
  final String? changelog;

  factory ReleaseInfo.fromJson(Map<String, dynamic> json) {
    final Object? platformRaw = json['platform'];
    final Object? versionRaw = json['version'];
    if (platformRaw == null || versionRaw == null) {
      throw const FormatException('Release requires platform and version');
    }
    return ReleaseInfo(
      platform: platformRaw.toString(),
      version: versionRaw.toString(),
      name: _stringOrNull(json['name']),
      url: _stringOrNull(json['url'] ?? json['downloadUrl']),
      publishedAt: _stringOrNull(json['publishedAt'] ?? json['published_at']),
      size: _stringOrNull(json['size']),
      format: _stringOrNull(json['format']),
      changelog: _stringOrNull(json['changelog']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'platform': platform,
    'version': version,
    if (name != null) 'name': name,
    if (url != null) 'url': url,
    if (publishedAt != null) 'publishedAt': publishedAt,
    if (size != null) 'size': size,
    if (format != null) 'format': format,
    if (changelog != null) 'changelog': changelog,
  };

  static String? _stringOrNull(Object? value) {
    if (value == null) return null;
    final String text = value.toString();
    return text.isEmpty ? null : text;
  }

  @override
  bool operator ==(Object other) =>
      other is ReleaseInfo &&
      other.platform == platform &&
      other.version == version &&
      other.name == name &&
      other.url == url;

  @override
  int get hashCode => Object.hash(platform, version, name, url);

  @override
  String toString() => 'ReleaseInfo($platform $version)';
}
