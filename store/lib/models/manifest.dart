import 'package:yaml/yaml.dart';

import 'json_utils.dart';
import 'release_flags.dart';
import 'store_category.dart';

/// Parsed `<slug>.store.md` manifest: YAML frontmatter + markdown body.
///
/// The file name (minus the `.store.md` suffix) is the store id.
class Manifest {
  const Manifest({
    required this.name,
    required this.github,
    required this.category,
    this.logo,
    this.screenshots = const <String>[],
    this.description,
    this.readme,
    this.tags = const <String>[],
    this.author,
    this.release = const ReleaseFlags.none(),
    this.body = '',
  });

  static const String fileSuffix = '.store.md';

  final String name;

  /// `https://github.com/owner/repo`
  final String github;

  final String category;
  final String? logo;
  final List<String> screenshots;
  final String? description;

  /// Markdown body override; falls back to the repository README.
  final String? readme;
  final List<String> tags;
  final String? author;
  final ReleaseFlags release;

  /// Markdown body of the manifest (everything after the frontmatter).
  final String body;

  /// Derives the store id from a manifest file name
  /// (`my-tool.store.md` → `my-tool`).
  static String idFromFileName(String fileName) {
    final String trimmed = fileName.trim();
    if (trimmed.endsWith(fileSuffix)) {
      return trimmed.substring(0, trimmed.length - fileSuffix.length);
    }
    return trimmed;
  }

  /// Parses a full manifest document (frontmatter delimited by `---` lines).
  factory Manifest.parse(String source) {
    final _FrontmatterSplit split = _splitFrontmatter(source);
    final Object? loaded = loadYaml(split.frontmatter);
    if (loaded is! Map) {
      throw const FormatException('Manifest frontmatter must be a YAML map');
    }
    final Map<String, dynamic> json = loaded
        .map((Object? k, Object? v) => MapEntry(k.toString(), _convert(v)));
    return Manifest.fromJson(json, body: split.body);
  }

  factory Manifest.fromJson(Map<String, dynamic> json, {String body = ''}) {
    final String name = requiredString(json, 'name');
    final String github = requiredString(json, 'github');
    final String category = requiredString(json, 'category');
    if (!StoreCategories.isValid(category)) {
      throw FormatException('Invalid category: $category');
    }
    return Manifest(
      name: name,
      github: github,
      category: StoreCategories.normalize(category),
      logo: jsonString(json['logo']),
      screenshots: jsonStringList(json['screenshots']),
      description: jsonString(json['description']),
      readme: jsonString(json['readme']),
      tags: jsonStringList(json['tags']),
      author: jsonString(json['author']),
      release: ReleaseFlags.fromJson(
        json['release'] is Map<String, dynamic>
            ? json['release'] as Map<String, dynamic>
            : null,
      ),
      body: body,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'github': github,
    'category': category,
    if (logo != null) 'logo': logo,
    if (screenshots.isNotEmpty) 'screenshots': screenshots,
    if (description != null) 'description': description,
    if (readme != null) 'readme': readme,
    if (tags.isNotEmpty) 'tags': tags,
    if (author != null) 'author': author,
    'release': release.toJson(),
  };

  /// Serialises the manifest back to a `<slug>.store.md` document.
  String toFile(String id) {
    final StringBuffer buffer = StringBuffer()
      ..writeln('---')
      ..writeln(_toYaml(toJson()))
      ..writeln('---')
      ..writeln()
      ..write(body);
    return buffer.toString();
  }

  /// Recursively converts `YamlNode` graphs into plain Dart collections.
  static Object? _convert(Object? value) {
    if (value is YamlMap) {
      return value.map(
        (Object? k, Object? v) => MapEntry(k.toString(), _convert(v)),
      );
    }
    if (value is YamlList) {
      return value.map(_convert).toList();
    }
    if (value is YamlScalar) return value.value;
    return value;
  }

  /// Minimal emitter for the flat/nested structure produced by [toJson].
  static String _toYaml(Map<String, dynamic> json, [int indent = 0]) {
    final String pad = '  ' * indent;
    final StringBuffer buffer = StringBuffer();
    json.forEach((String key, Object? value) {
      if (value is Map<String, dynamic>) {
        buffer.writeln('$pad$key:');
        buffer.write(_toYaml(value, indent + 1));
      } else if (value is List) {
        if (value.isEmpty) {
          buffer.writeln('$pad$key: []');
        } else {
          buffer.writeln('$pad$key:');
          for (final Object? entry in value) {
            buffer.writeln('$pad  - $entry');
          }
        }
      } else if (value == null) {
        buffer.writeln('$pad$key:');
      } else if (value is String &&
          (value.contains(':') || value.contains('#') || value.isEmpty)) {
        buffer.writeln("$pad$key: '${value.replaceAll("'", "''")}'");
      } else {
        buffer.writeln('$pad$key: $value');
      }
    });
    return buffer.toString();
  }

  static _FrontmatterSplit _splitFrontmatter(String source) {
    final List<String> lines = source.replaceAll('\r\n', '\n').split('\n');
    if (lines.isEmpty || lines.first.trim() != '---') {
      throw const FormatException('Manifest must start with --- frontmatter');
    }
    for (int i = 1; i < lines.length; i++) {
      if (lines[i].trim() == '---') {
        return _FrontmatterSplit(
          frontmatter: lines.sublist(1, i).join('\n'),
          body: lines.sublist(i + 1).join('\n').trim(),
        );
      }
    }
    throw const FormatException('Unterminated manifest frontmatter');
  }
}

class _FrontmatterSplit {
  const _FrontmatterSplit({required this.frontmatter, required this.body});

  final String frontmatter;
  final String body;
}
