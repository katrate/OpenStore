/// Category identifiers used by `<slug>.store.md` manifests and the
/// `/api/v1/category/:category` endpoint.
abstract final class StoreCategories {
  /// Native / packaged applications.
  static const String app = 'app';

  /// File-based AI skills (installed by syncing into a local folder).
  static const String aiSkill = 'ai-skill';

  /// Command line tools.
  static const String cliTool = 'cli-tool';

  /// Developer tooling and utilities.
  static const String tools = 'tools';

  /// Programming languages and language tooling.
  static const String language = 'language';

  /// Prefix for user defined types: `custom:<your-type>`.
  static const String customPrefix = 'custom:';

  /// First-class categories, in display order.
  static const List<String> core = <String>[
    app,
    aiSkill,
    cliTool,
    tools,
    language,
  ];

  /// True when [raw] is a valid category value.
  static bool isValid(String raw) {
    if (core.contains(raw)) return true;
    final String normalized = raw.trim().toLowerCase();
    return normalized.startsWith(customPrefix) &&
        normalized.length > customPrefix.length;
  }

  /// Normalises a raw category value (lower-cased, trimmed).
  static String normalize(String raw) => raw.trim().toLowerCase();

  /// The `custom:<type>` portion of [raw], or `null` for core categories.
  static String? customTypeOf(String raw) {
    final String normalized = normalize(raw);
    if (!normalized.startsWith(customPrefix)) return null;
    final String type = normalized.substring(customPrefix.length);
    return type.isEmpty ? null : type;
  }

  /// True for file-based content installed by syncing into a folder.
  static bool isSyncable(String raw) =>
      normalize(raw) == aiSkill;
}
