import '../models/item_detail.dart';
import '../models/listing_item.dart';
import 'api_client.dart';
import 'mock_store_repository.dart';

/// Data source abstraction consumed by [StoreController].
///
/// Implementations: [RemoteStoreRepository] (backend API),
/// [MockStoreRepository] (offline demo data) and
/// [ResilientStoreRepository] (backend with automatic demo fallback).
abstract class StoreRepository {
  /// True when the last successful load came from demo data instead of the
  /// backend. UI shows a subtle "offline / demo data" indicator.
  bool get isOffline;

  Future<List<ListingItem>> fetchIndex();

  Future<List<ListingItem>> fetchTrending();

  Future<List<ListingItem>> fetchNew();

  Future<List<ListingItem>> fetchCategory(String category);

  Future<ItemDetail> fetchItem(String id);

  /// Best-effort download acknowledgement; implementations must not throw.
  Future<void> trackDownload({
    required String itemId,
    required String platform,
    String? version,
  });
}

/// Loads everything from the OpenStore backend via [ApiClient].
class RemoteStoreRepository implements StoreRepository {
  RemoteStoreRepository(this._api);

  final ApiClient _api;

  @override
  bool get isOffline => false;

  @override
  Future<List<ListingItem>> fetchIndex() => _api.fetchIndex();

  @override
  Future<List<ListingItem>> fetchTrending() => _api.fetchTrending();

  @override
  Future<List<ListingItem>> fetchNew() => _api.fetchNew();

  @override
  Future<List<ListingItem>> fetchCategory(String category) =>
      _api.fetchCategory(category);

  @override
  Future<ItemDetail> fetchItem(String id) => _api.fetchItem(id);

  @override
  Future<void> trackDownload({
    required String itemId,
    required String platform,
    String? version,
  }) => _api.trackDownload(
    itemId: itemId,
    platform: platform,
    version: version,
  );
}

/// Backend-first repository that permanently falls back to
/// [MockStoreRepository] once the backend proves unreachable.
class ResilientStoreRepository implements StoreRepository {
  ResilientStoreRepository(this._remote, {StoreRepository? fallback})
    : _fallback = fallback ?? MockStoreRepository();

  final StoreRepository _remote;
  final StoreRepository _fallback;
  bool _offline = false;

  @override
  bool get isOffline => _offline;

  /// Marks the backend as unavailable (used by tests and health checks).
  void markOffline() => _offline = true;

  Future<T> _guard<T>(Future<T> Function(StoreRepository source) call) async {
    if (_offline) return call(_fallback);
    try {
      return await call(_remote);
    } on ApiException {
      _offline = true;
      return call(_fallback);
    } on Exception {
      _offline = true;
      return call(_fallback);
    }
  }

  @override
  Future<List<ListingItem>> fetchIndex() => _guard((s) => s.fetchIndex());

  @override
  Future<List<ListingItem>> fetchTrending() =>
      _guard((s) => s.fetchTrending());

  @override
  Future<List<ListingItem>> fetchNew() => _guard((s) => s.fetchNew());

  @override
  Future<List<ListingItem>> fetchCategory(String category) =>
      _guard((s) => s.fetchCategory(category));

  @override
  Future<ItemDetail> fetchItem(String id) =>
      _guard((s) => s.fetchItem(id));

  @override
  Future<void> trackDownload({
    required String itemId,
    required String platform,
    String? version,
  }) async {
    try {
      await _guard((s) => s.trackDownload(
            itemId: itemId,
            platform: platform,
            version: version,
          ));
    } on Exception {
      // Download tracking is telemetry only — never surface it to the UI.
    }
  }
}
