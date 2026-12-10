import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../services/key_value_store.dart';

/// A locally registered install (downloaded release) or sync (copied files).
class InstalledEntry {
  const InstalledEntry({
    required this.id,
    required this.name,
    required this.category,
    this.logo,
    this.installedVersion,
    this.latestVersion,
    this.syncFolder,
    this.installedAt,
    this.github,
  });

  final String id;
  final String name;
  final String category;
  final String? logo;

  /// Version currently on disk (absent for sync items without versions).
  final String? installedVersion;

  /// Newest version known from the store catalogue.
  final String? latestVersion;

  /// Local folder for sync-type items (e.g. AI skills).
  final String? syncFolder;

  /// ISO-8601 install timestamp.
  final String? installedAt;
  final String? github;

  bool get isSync => syncFolder != null;

  /// True when the catalogue knows a newer version than [installedVersion].
  bool get hasUpdate {
    final String? latest = latestVersion;
    if (latest == null || latest.isEmpty) return false;
    return installedVersion != latest;
  }

  factory InstalledEntry.fromJson(Map<String, dynamic> json) {
    return InstalledEntry(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'app',
      logo: json['logo'] as String?,
      installedVersion: json['installedVersion'] as String?,
      latestVersion: json['latestVersion'] as String?,
      syncFolder: json['syncFolder'] as String?,
      installedAt: json['installedAt'] as String?,
      github: json['github'] as String?,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'category': category,
    if (logo != null) 'logo': logo,
    if (installedVersion != null) 'installedVersion': installedVersion,
    if (latestVersion != null) 'latestVersion': latestVersion,
    if (syncFolder != null) 'syncFolder': syncFolder,
    if (installedAt != null) 'installedAt': installedAt,
    if (github != null) 'github': github,
  };

  InstalledEntry copyWith({
    String? installedVersion,
    String? latestVersion,
    String? syncFolder,
  }) => InstalledEntry(
    id: id,
    name: name,
    category: category,
    logo: logo,
    installedVersion: installedVersion ?? this.installedVersion,
    latestVersion: latestVersion ?? this.latestVersion,
    syncFolder: syncFolder ?? this.syncFolder,
    installedAt: installedAt,
    github: github,
  );
}

/// In-memory registry of installed / synced items, persisted through a
/// [KeyValueStore] (a `shared_preferences` stub in production).
class InstalledItemsController extends ChangeNotifier {
  InstalledItemsController(this._store);

  static const String _storageKey = 'installed_items';

  final KeyValueStore _store;
  List<InstalledEntry> _entries = const <InstalledEntry>[];
  bool _loaded = false;

  bool get loaded => _loaded;
  List<InstalledEntry> get entries => List.unmodifiable(_entries);

  int get updateCount => _entries.where((InstalledEntry e) => e.hasUpdate).length;

  bool get hasUpdates => updateCount > 0;

  bool isInstalled(String id) => entryFor(id) != null;

  InstalledEntry? entryFor(String id) {
    for (final InstalledEntry entry in _entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  /// Restores the registry from disk.
  Future<void> load() async {
    final String? raw = await _store.read(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is List) {
          _entries = decoded
              .whereType<Map<String, dynamic>>()
              .map(InstalledEntry.fromJson)
              .where((InstalledEntry e) => e.id.isNotEmpty)
              .toList(growable: false);
        }
      } on FormatException {
        _entries = const <InstalledEntry>[];
      }
    }
    _loaded = true;
    notifyListeners();
  }

  /// Registers an install or sync; overwrites any previous entry for [id].
  Future<void> install(InstalledEntry entry) async {
    _entries = <InstalledEntry>[
      for (final InstalledEntry existing in _entries)
        if (existing.id != entry.id) existing,
      entry,
    ];
    await _persist();
  }

  /// Refreshes the stored "latest" version from the catalogue.
  Future<void> syncLatestVersions(
    Map<String, String> latestById,
  ) async {
    bool changed = false;
    _entries = _entries.map((InstalledEntry entry) {
      final String? latest = latestById[entry.id];
      if (latest == null || latest == entry.latestVersion) return entry;
      changed = true;
      return entry.copyWith(latestVersion: latest);
    }).toList(growable: false);
    if (changed) await _persist();
  }

  /// Marks an entry as updated to its latest version.
  Future<void> markUpdated(String id) async {
    final int index = _entries.indexWhere((InstalledEntry e) => e.id == id);
    if (index == -1) return;
    final InstalledEntry entry = _entries[index];
    _entries = List<InstalledEntry>.of(_entries)
      ..[index] = entry.copyWith(installedVersion: entry.latestVersion);
    await _persist();
  }

  /// Marks every entry with an available update as updated.
  Future<void> updateAll() async {
    _entries = _entries
        .map((InstalledEntry entry) =>
            entry.hasUpdate ? entry.copyWith(installedVersion: entry.latestVersion) : entry)
        .toList(growable: false);
    await _persist();
  }

  /// Removes an entry (uninstall / unsync).
  Future<void> uninstall(String id) async {
    _entries = _entries
        .where((InstalledEntry entry) => entry.id != id)
        .toList(growable: false);
    await _persist();
  }

  Future<void> _persist() async {
    final String encoded = jsonEncode(
      _entries.map((InstalledEntry e) => e.toJson()).toList(),
    );
    await _store.write(_storageKey, encoded);
    notifyListeners();
  }
}
