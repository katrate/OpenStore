import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/item_detail.dart';
import '../models/json_utils.dart';
import '../models/listing_item.dart';

/// Thrown when the backend cannot be reached or answers with a malformed
/// payload. The UI treats this as "backend unavailable" and falls back to
/// demo data.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($message, statusCode: $statusCode)';
}

/// Thin HTTP client for the OpenStore backend.
///
/// Every response is expected to use the `{success, data?, error?}` envelope
/// described in the API contract; anything else raises [ApiException].
class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    Duration? timeout,
  }) : _client = client ?? http.Client(),
       _baseUrl = (baseUrl ?? AppConfig.baseUrl).replaceAll(RegExp(r'/+$'), ''),
       _timeout = timeout ?? AppConfig.requestTimeout;

  static const String _apiPrefix = AppConfig.apiPrefix;

  final http.Client _client;
  final String _baseUrl;
  final Duration _timeout;

  /// Full URL for a path such as `/index`.
  String urlFor(String path) {
    final String normalized = path.startsWith('/') ? path : '/$path';
    return '$_baseUrl$_apiPrefix$normalized';
  }

  Future<Map<String, dynamic>> _getEnvelope(String path) async {
    final Uri uri = Uri.parse(urlFor(path));
    late final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const <String, String>{'Accept': 'application/json'})
          .timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('Request timed out');
    } on http.ClientException catch (error) {
      throw ApiException(error.message);
    } on FormatException catch (error) {
      throw ApiException('Invalid URL: ${error.message}');
    }
    return _decodeEnvelope(response);
  }

  Future<Map<String, dynamic>> _postEnvelope(
    String path,
    Map<String, dynamic> body,
  ) async {
    final Uri uri = Uri.parse(urlFor(path));
    late final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: const <String, String>{
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('Request timed out');
    } on http.ClientException catch (error) {
      throw ApiException(error.message);
    } on FormatException catch (error) {
      throw ApiException('Invalid URL: ${error.message}');
    }
    return _decodeEnvelope(response);
  }

  Map<String, dynamic> _decodeEnvelope(http.Response response) {
    final Object? decoded = _tryDecode(response.body);
    if (decoded is! Map) {
      throw ApiException(
        'Malformed response',
        statusCode: response.statusCode,
      );
    }
    final Map<String, dynamic> envelope = decoded
        .map((Object? k, Object? v) => MapEntry(k.toString(), v));
    if (response.statusCode >= 400) {
      throw ApiException(
        jsonString(envelope['error']) ?? 'Request failed',
        statusCode: response.statusCode,
      );
    }
    if (envelope['success'] != true) {
      throw ApiException(
        jsonString(envelope['error']) ?? 'Request was not successful',
        statusCode: response.statusCode,
      );
    }
    return envelope;
  }

  static Object? _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  Future<List<ListingItem>> _list(String path) async {
    final Map<String, dynamic> envelope = await _getEnvelope(path);
    return jsonObjectList(envelope['data'])
        .map(ListingItem.fromJson)
        .toList(growable: false);
  }

  /// `GET /api/v1/index`
  Future<List<ListingItem>> fetchIndex() => _list(AppConfig.indexEndpoint);

  /// `GET /api/v1/trending`
  Future<List<ListingItem>> fetchTrending() =>
      _list(AppConfig.trendingEndpoint);

  /// `GET /api/v1/new`
  Future<List<ListingItem>> fetchNew() => _list(AppConfig.newEndpoint);

  /// `GET /api/v1/category/:category`
  Future<List<ListingItem>> fetchCategory(String category) =>
      _list(AppConfig.categoryEndpoint(Uri.encodeComponent(category)));

  /// `GET /api/v1/items/:id`
  Future<ItemDetail> fetchItem(String id) async {
    final Map<String, dynamic> envelope = await _getEnvelope(
      AppConfig.itemEndpoint(Uri.encodeComponent(id)),
    );
    final Map<String, dynamic>? data = envelope['data'] is Map
        ? (envelope['data'] as Map)
              .map((Object? k, Object? v) => MapEntry(k.toString(), v))
        : null;
    if (data == null) throw const ApiException('Item payload missing');
    return ItemDetail.fromJson(data);
  }

  /// `POST /api/v1/download` — ack that increments the download counter.
  /// Best effort: the UI never blocks on it.
  Future<void> trackDownload({
    required String itemId,
    required String platform,
    required String? version,
  }) async {
    await _postEnvelope(AppConfig.downloadEndpoint, <String, dynamic>{
      'itemId': itemId,
      'platform': platform,
      'version': ?version,
    });
  }

  /// `GET /api/v1/health`
  Future<bool> health() async {
    try {
      final Map<String, dynamic> envelope = await _getEnvelope(
        AppConfig.healthEndpoint,
      );
      return envelope['success'] == true;
    } on ApiException {
      return false;
    }
  }

  void dispose() => _client.close();
}
