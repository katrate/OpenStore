import 'package:flutter/foundation.dart';

import '../models/item_detail.dart';
import '../models/listing_item.dart';
import '../models/store_category.dart';
import '../services/store_repository.dart';

/// Catalog state: index, curated rows, detail cache and search.
///
/// Loads from the configured [StoreRepository]; when the backend is
/// unreachable the repository transparently serves demo data and
/// [isOffline] becomes `true`.
class StoreController extends ChangeNotifier {
  StoreController(this._repository);

  final StoreRepository _repository;

  List<ListingItem> _index = const <ListingItem>[];
  List<ListingItem> _trending = const <ListingItem>[];
  List<ListingItem> _newAndUpdated = const <ListingItem>[];
  final Map<String, ItemDetail> _details = <String, ItemDetail>{};
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;
  bool get isOffline => _repository.isOffline;

  List<ListingItem> get index => _index;
  List<ListingItem> get trending => _trending;
  List<ListingItem> get newAndUpdated => _newAndUpdated;

  /// Sorted by download count, descending (top downloads row).
  List<ListingItem> get topDownloads {
    final List<ListingItem> sorted = List<ListingItem>.of(_index)
      ..sort((ListingItem a, ListingItem b) =>
          b.downloadCount.compareTo(a.downloadCount));
    return sorted;
  }

  /// All distinct categories present in the catalogue, core first.
  List<String> get categories {
    final Set<String> present = _index
        .map((ListingItem item) => item.category)
        .toSet();
    final List<String> custom = present
        .where((String category) => !StoreCategories.core.contains(category))
        .toList()
      ..sort();
    return <String>[
      for (final String category in StoreCategories.core)
        if (present.contains(category)) category,
      ...custom,
    ];
  }

  int countFor(String category) => _index
      .where((ListingItem item) => item.category == category)
      .length;

  List<ListingItem> byCategory(String category) => _index
      .where((ListingItem item) => item.category == category)
      .toList(growable: false);

  /// Live filtering across name, description, tags, category and author.
  List<ListingItem> search(String query) {
    final String needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const <ListingItem>[];
    return _index.where((ListingItem item) {
      if (item.name.toLowerCase().contains(needle)) return true;
      if ((item.description ?? '').toLowerCase().contains(needle)) return true;
      if (item.category.toLowerCase().contains(needle)) return true;
      if ((item.author ?? '').toLowerCase().contains(needle)) return true;
      return item.tags.any((String tag) => tag.toLowerCase().contains(needle));
    }).toList(growable: false);
  }

  ListingItem? itemById(String id) {
    for (final ListingItem item in _index) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Detail payload for [id], cached after the first successful fetch.
  Future<ItemDetail> fetchDetail(String id) async {
    final ItemDetail? cached = _details[id];
    if (cached != null) return cached;
    final ItemDetail detail = await _repository.fetchItem(id);
    _details[id] = detail;
    return detail;
  }

  ItemDetail? detailFor(String id) => _details[id];

  /// Registers a download with the backend (best effort).
  Future<void> trackDownload({
    required String itemId,
    required String platform,
    String? version,
  }) => _repository.trackDownload(
    itemId: itemId,
    platform: platform,
    version: version,
  );

  /// Loads (or reloads) the catalogue.
  Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _index = await _repository.fetchIndex();
    } catch (error) {
      _loading = false;
      _loaded = true;
      _error = error is StateError
          ? error.message
          : 'Could not load the store';
      notifyListeners();
      return;
    }

    _trending = await _loadCurated(
      _repository.fetchTrending,
      fallback: _byStars,
    );
    _newAndUpdated = await _loadCurated(
      _repository.fetchNew,
      fallback: _byDate,
    );

    _loading = false;
    _loaded = true;
    notifyListeners();
  }

  Future<List<ListingItem>> _loadCurated(
    Future<List<ListingItem>> Function() fetch, {
    required List<ListingItem> Function() fallback,
  }) async {
    try {
      final List<ListingItem> result = await fetch();
      if (result.isNotEmpty) return result;
    } on Exception {
      // Curated rows are decorative: derive them from the index instead.
    }
    return fallback();
  }

  List<ListingItem> _byStars() {
    final List<ListingItem> sorted = List<ListingItem>.of(_index)
      ..sort((ListingItem a, ListingItem b) => b.stars.compareTo(a.stars));
    return sorted.take(6).toList(growable: false);
  }

  List<ListingItem> _byDate() {
    final List<ListingItem> sorted = List<ListingItem>.of(_index)
      ..sort((ListingItem a, ListingItem b) =>
          _date(b).compareTo(_date(a)));
    return sorted.take(6).toList(growable: false);
  }

  static DateTime _date(ListingItem item) =>
      DateTime.tryParse(item.publishedAt ?? '') ?? DateTime(1970);
}
