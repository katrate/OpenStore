/// Small null-safe helpers shared by the OpenStore JSON models.
library;

/// Returns [value] as a trimmed non-empty `String`, or `null`.
String? jsonString(Object? value) {
  if (value == null) return null;
  final String text = value.toString().trim();
  return text.isEmpty ? null : text;
}

/// Returns [value] as a non-negative `int`, or [fallback].
int jsonInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

/// Returns [value] as a `bool`, or [fallback].
bool jsonBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  return switch (value?.toString().trim().toLowerCase()) {
    'true' || 'y' || 'yes' || '1' => true,
    'false' || 'n' || 'no' || '0' => false,
    _ => fallback,
  };
}

/// Returns [value] as a `List<String>`, ignoring nulls and blank entries.
List<String> jsonStringList(Object? value) {
  if (value is! List) return const <String>[];
  return value
      .map((Object? e) => e.toString().trim())
      .where((String e) => e.isNotEmpty)
      .toList(growable: false);
}

/// Returns [value] as a `List<Map<String, dynamic>>`, skipping malformed
/// entries rather than failing the whole parse.
List<Map<String, dynamic>> jsonObjectList(Object? value) {
  if (value is! List) return const <Map<String, dynamic>>[];
  return value
      .whereType<Map<Object?, Object?>>()
      .map(
        (Map<Object?, Object?> entry) =>
            entry.map((Object? k, Object? v) => MapEntry(k.toString(), v)),
      )
      .toList(growable: false);
}

/// Throws a [FormatException] naming [field] when [value] is missing or blank.
String requiredString(Map<String, dynamic> json, String field) {
  final String? value = jsonString(json[field]);
  if (value == null) {
    throw FormatException('Missing required field: $field');
  }
  return value;
}
