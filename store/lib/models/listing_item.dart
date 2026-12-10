import 'json_utils.dart';
import 'release_flags.dart';
import 'store_category.dart';

/// A single store listing, as returned by `GET /api/v1/index`,
/// `GET /api/v1/trending`, `GET /api/v1/new` and `GET /api/v1/category/:c`.
class ListingItem {
  const ListingItem({
    required this.id,
    required this.name,
    required this.category,
    this.github,
    this.logo,
    this.description,
    this.author,
    this.latestVersion,
    this.publishedAt,
    this.screenshots = const <String>[],
    this.tags = const <String>[],
    this.stars = 0,
    this.downloadCount = 0,
    this.release = const ReleaseFlags.none(),
  });

  /// Manifest id: file name minus the `.store.md` suffix.
  final String id;
  final String name;

  /// One of `app`, `ai-skill`, `cli-tool`, `tools`, `language`,
  /// `custom:<your-type>`.
  final String category;

  /// Canonical repository URL, e.g. `https://github.com/owner/repo`.
  final String? github;

  /// Logo path or URL (relative asset paths are resolved by the backend).
  final String? logo;

  /// Short description; falls back to the repository description server side.
  final String? description;

  /// Repository owner / manifest author.
  final String? author;
  final String? latestVersion;
  final String? publishedAt;

  final List<String> screenshots;
  final List<String> tags;

  /// GitHub star count.
  final int stars;

  /// Total downloads across all platforms.
  final int downloadCount;

  /// Per-platform release availability.
  final ReleaseFlags release;

  factory ListingItem.fromJson(Map<String, dynamic> json) {
    final String id = requiredString(json, 'id');
    final String name = requiredString(json, 'name');
    return ListingItem(
      id: id,
      name: name,
      category: StoreCategories.normalize(
        jsonString(json['category']) ?? StoreCategories.app,
      ),
      github: jsonString(json['github'] ?? json['repo']),
      logo: jsonString(json['logo']),
      description: jsonString(json['description']),
      author: jsonString(json['author']),
      latestVersion: jsonString(json['latestVersion'] ?? json['latest_version']),
      publishedAt: jsonString(json['publishedAt'] ?? json['published_at']),
      screenshots: jsonStringList(json['screenshots']),
      tags: jsonStringList(json['tags']),
      stars: jsonInt(json['stars']),
      downloadCount: jsonInt(
        json['downloadCount'] ?? json['download_count'],
      ),
      release: ReleaseFlags.fromJson(
        json['release'] is Map<Object?, Object?>
            ? (json['release'] as Map<Object?, Object?>)
                .map((Object? k, Object? v) => MapEntry(k.toString(), v))
            : null,
      ),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'category': category,
    if (github != null) 'github': github,
    if (logo != null) 'logo': logo,
    if (description != null) 'description': description,
    if (author != null) 'author': author,
    if (latestVersion != null) 'latestVersion': latestVersion,
    if (publishedAt != null) 'publishedAt': publishedAt,
    'screenshots': screenshots,
    'tags': tags,
    'stars': stars,
    'downloadCount': downloadCount,
    'release': release.toJson(),
  };

  ListingItem copyWith({
    String? name,
    String? category,
    String? logo,
    String? description,
    String? author,
    String? latestVersion,
    String? publishedAt,
    List<String>? screenshots,
    List<String>? tags,
    int? stars,
    int? downloadCount,
    ReleaseFlags? release,
  }) => ListingItem(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    github: github,
    logo: logo ?? this.logo,
    description: description ?? this.description,
    author: author ?? this.author,
    latestVersion: latestVersion ?? this.latestVersion,
    publishedAt: publishedAt ?? this.publishedAt,
    screenshots: screenshots ?? this.screenshots,
    tags: tags ?? this.tags,
    stars: stars ?? this.stars,
    downloadCount: downloadCount ?? this.downloadCount,
    release: release ?? this.release,
  );

  /// True when this listing is installed by syncing files into a folder
  /// instead of downloading a platform release asset.
  bool get isSyncable => StoreCategories.isSyncable(category);

  /// True when the listing declares at least one platform release.
  bool get hasAnyRelease => release.hasAnyRelease;

  @override
  bool operator ==(Object other) =>
      other is ListingItem && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ListingItem($id, $name)';
}
