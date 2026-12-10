import 'json_utils.dart';
import 'listing_item.dart';
import 'release_flags.dart';
import 'release_info.dart';
import 'store_category.dart';

/// Full detail payload from `GET /api/v1/items/:id`.
class ItemDetail {
  const ItemDetail({
    required this.id,
    required this.name,
    required this.category,
    this.github,
    this.logo,
    this.description,
    this.readme,
    this.author,
    this.latestVersion,
    this.publishedAt,
    this.screenshots = const <String>[],
    this.tags = const <String>[],
    this.stars = 0,
    this.downloadCount = 0,
    this.release = const ReleaseFlags.none(),
    this.releases = const <ReleaseInfo>[],
    this.changelog,
  });

  final String id;
  final String name;
  final String category;
  final String? github;
  final String? logo;
  final String? description;

  /// Repository README (markdown), optionally overridden by the manifest
  /// `readme:` field.
  final String? readme;
  final String? author;
  final String? latestVersion;
  final String? publishedAt;
  final List<String> screenshots;
  final List<String> tags;
  final int stars;
  final int downloadCount;
  final ReleaseFlags release;

  /// One entry per platform that has a release.
  final List<ReleaseInfo> releases;

  /// "What's new" notes for the latest release.
  final String? changelog;

  factory ItemDetail.fromJson(Map<String, dynamic> json) {
    final String id = requiredString(json, 'id');
    final String name = requiredString(json, 'name');
    return ItemDetail(
      id: id,
      name: name,
      category: StoreCategories.normalize(
        jsonString(json['category']) ?? 'app',
      ),
      github: jsonString(json['github'] ?? json['repo']),
      logo: jsonString(json['logo']),
      description: jsonString(json['description']),
      readme: jsonString(json['readme']),
      author: jsonString(json['author']),
      latestVersion: jsonString(json['latestVersion'] ?? json['latest_version']),
      publishedAt: jsonString(json['publishedAt'] ?? json['published_at']),
      screenshots: jsonStringList(json['screenshots']),
      tags: jsonStringList(json['tags']),
      stars: jsonInt(json['stars']),
      downloadCount: jsonInt(json['downloadCount'] ?? json['download_count']),
      release: ReleaseFlags.fromJson(
        json['release'] is Map<Object?, Object?>
            ? (json['release'] as Map<Object?, Object?>)
                .map((Object? k, Object? v) => MapEntry(k.toString(), v))
            : null,
      ),
      releases: _parseReleases(json['releases']),
      changelog: jsonString(json['changelog'] ?? json['whatsNew']),
    );
  }

  /// Accepts either a list of releases or a platform-keyed map
  /// (`{"windows": {...}, "linux": {...}}`).
  static List<ReleaseInfo> _parseReleases(Object? raw) {
    if (raw is Map) {
      return raw.entries
          .map((MapEntry<Object?, Object?> entry) {
            final Object? value = entry.value;
            if (value is! Map) return null;
            final Map<String, dynamic> map = value
                .map((Object? k, Object? v) => MapEntry(k.toString(), v));
            map.putIfAbsent('platform', () => entry.key.toString());
            try {
              return ReleaseInfo.fromJson(map);
            } on FormatException {
              return null;
            }
          })
          .whereType<ReleaseInfo>()
          .toList(growable: false);
    }
    return jsonObjectList(raw)
        .map((Map<String, dynamic> e) {
          try {
            return ReleaseInfo.fromJson(e);
          } on FormatException {
            return null;
          }
        })
        .whereType<ReleaseInfo>()
        .toList(growable: false);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'category': category,
    if (github != null) 'github': github,
    if (logo != null) 'logo': logo,
    if (description != null) 'description': description,
    if (readme != null) 'readme': readme,
    if (author != null) 'author': author,
    if (latestVersion != null) 'latestVersion': latestVersion,
    if (publishedAt != null) 'publishedAt': publishedAt,
    'screenshots': screenshots,
    'tags': tags,
    'stars': stars,
    'downloadCount': downloadCount,
    'release': release.toJson(),
    'releases': releases.map((ReleaseInfo r) => r.toJson()).toList(),
    if (changelog != null) 'changelog': changelog,
  };

  /// Release asset for [platform], or `null` when unavailable.
  ReleaseInfo? releaseFor(String platform) {
    for (final ReleaseInfo release in releases) {
      if (release.platform == platform) return release;
    }
    return null;
  }

  /// Flattens back into the list shape used by the home/category screens.
  ListingItem get toListingItem => ListingItem(
    id: id,
    name: name,
    category: category,
    github: github,
    logo: logo,
    description: description,
    author: author,
    latestVersion: latestVersion,
    publishedAt: publishedAt,
    screenshots: screenshots,
    tags: tags,
    stars: stars,
    downloadCount: downloadCount,
    release: release,
  );

  @override
  bool operator ==(Object other) => other is ItemDetail && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ItemDetail($id)';
}
