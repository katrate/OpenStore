import 'package:shared_preferences/shared_preferences.dart';

/// Minimal persistence abstraction for the installed-items registry.
///
/// The app wires a [SharedPreferencesKeyValueStore] in production; tests and
/// environments without the plugin fall back to [InMemoryKeyValueStore].
abstract class KeyValueStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

/// Non-persistent store (tests, ephemeral sessions).
class InMemoryKeyValueStore implements KeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? seed])
      : _values = Map<String, String>.of(seed ?? const <String, String>{});

  final Map<String, String> _values;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
  }
}

/// `shared_preferences` backed store with a graceful in-memory fallback.
class SharedPreferencesKeyValueStore implements KeyValueStore {
  SharedPreferencesKeyValueStore(this._prefs);

  static const String prefix = 'openstore.';

  final SharedPreferences _prefs;

  /// Returns a persistent store, or an in-memory store when the plugin is
  /// unavailable (unit tests, unsupported embedders).
  static Future<KeyValueStore> persistent() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return SharedPreferencesKeyValueStore(prefs);
    } on Exception {
      return InMemoryKeyValueStore();
    }
  }

  @override
  Future<String?> read(String key) async => _prefs.getString('$prefix$key');

  @override
  Future<void> write(String key, String value) async {
    await _prefs.setString('$prefix$key', value);
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove('$prefix$key');
  }
}
