import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../domain/entities/product.dart';
import 'api_product_mapper.dart';

/// Thin HTTP client for the public FastAPI catalog.
///
/// - List: `GET /api/v1/products`
/// - Detail: `GET /api/v1/products/{slug}`
class StoreApiClient {
  StoreApiClient({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 6),
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;

  /// Newest, most widely stocked products first.
  ///
  /// Follows pagination (capped by [maxPages]) so a live catalogue larger than
  /// one page is not silently truncated.
  Future<List<Product>> fetchProducts({
    int pageSize = 100,
    int maxPages = 5,
    String sort = 'popularity',
  }) async {
    final products = <Product>[];
    var fetched = 0;
    for (var page = 1; page <= maxPages; page++) {
      final uri = Uri.parse('$_baseUrl/api/v1/products').replace(
        queryParameters: {
          'page_size': '$pageSize',
          'page': '$page',
          'sort': sort,
        },
      );
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(timeout);
      _ensureOk(response);

      final payload = jsonDecode(utf8.decode(response.bodyBytes));
      if (payload is! Map<String, dynamic>) {
        throw const FormatException('Unexpected catalog response.');
      }
      final items = payload['items'];
      if (items is! List || items.isEmpty) break;

      products.addAll(
        items
            .whereType<Map<String, dynamic>>()
            .map(productFromListItem)
            .whereType<Product>(),
      );
      fetched += items.length;

      final total = _toInt(payload['total']);
      if (items.length < pageSize) break;
      if (total != null && fetched >= total) break;
    }
    return List<Product>.unmodifiable(products);
  }

  /// Number of active merchants, used by the home trust strip.
  Future<int> fetchMerchantCount() async {
    final uri = Uri.parse('$_baseUrl/api/v1/products/merchants');
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(timeout);
    _ensureOk(response);

    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! List) {
      throw const FormatException('Unexpected merchants response.');
    }
    return payload.length;
  }

  Future<Product> fetchProduct(String slug) async {
    final uri = Uri.parse(
      '$_baseUrl/api/v1/products/${Uri.encodeComponent(slug)}',
    );
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(timeout);
    _ensureOk(response);

    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Unexpected product response.');
    }
    final product = productFromDetail(payload);
    if (product == null) {
      throw FormatException('Unsupported product payload for "$slug".');
    }
    return product;
  }

  void _ensureOk(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StoreApiException(
        'Backend returned ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
  }
}

class StoreApiException implements Exception {
  const StoreApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'StoreApiException: $message';
}

int? _toInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value.toString().trim());
}
