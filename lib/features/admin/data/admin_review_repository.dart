import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/api_config.dart';
import '../../../core/data/api_product_mapper.dart';
import '../../../core/domain/entities/product.dart';

class ReviewListing {
  const ReviewListing({
    required this.id,
    required this.merchantKey,
    required this.rawTitle,
    required this.priceEgp,
    required this.url,
    required this.suggestedProductId,
    required this.suggestionReason,
    required this.category,
  });

  final int id;
  final String merchantKey;
  final String rawTitle;
  final String priceEgp;
  final String url;
  final int? suggestedProductId;
  final String? suggestionReason;
  final String? category;

  factory ReviewListing.fromJson(Map<String, dynamic> json) {
    return ReviewListing(
      id: _asInt(json['id']),
      merchantKey: json['merchant_key']?.toString() ?? '',
      rawTitle: json['raw_title']?.toString() ?? '',
      priceEgp: json['price_egp']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      suggestedProductId: _asIntOrNull(json['suggested_product_id']),
      suggestionReason: json['suggestion_reason']?.toString(),
      category: json['category']?.toString(),
    );
  }
}

class ReviewListingPage {
  const ReviewListingPage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<ReviewListing> items;
  final int total;
  final int page;
  final int pageSize;

  factory ReviewListingPage.fromJson(Map<String, dynamic> json) {
    final rows = json['items'];
    if (rows is! List) {
      throw const FormatException('Unexpected review queue response.');
    }
    return ReviewListingPage(
      items: rows
          .whereType<Map<String, dynamic>>()
          .map(ReviewListing.fromJson)
          .toList(growable: false),
      total: _asInt(json['total']),
      page: _asInt(json['page']),
      pageSize: _asInt(json['page_size']),
    );
  }
}

class AdminReviewException implements Exception {
  const AdminReviewException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Review request failed ($statusCode).';
}

class AdminReviewRepository {
  AdminReviewRepository({
    http.Client? client,
    String? baseUrl,
    Future<String?> Function()? tokenProvider,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.baseUrl,
       _tokenProvider = tokenProvider;

  final http.Client _client;
  final String _baseUrl;
  final Future<String?> Function()? _tokenProvider;

  Future<String> _accessToken() async {
    final provider = _tokenProvider;
    final token = provider != null
        ? await provider()
        : Firebase.apps.isEmpty
        ? null
        : await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sign in before opening the review queue.');
    }
    return token;
  }

  Future<ReviewListingPage> listUnmatched({int page = 1}) async {
    final token = await _accessToken();
    final uri = Uri.parse('$_baseUrl/api/v1/admin/review/listings').replace(
      queryParameters: {
        'status': 'unmatched',
        'page': '$page',
        'page_size': '50',
      },
    );
    final response = await _client
        .get(uri, headers: _headers(token))
        .timeout(const Duration(seconds: 8));
    _ensureOk(response);
    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Unexpected review queue response.');
    }
    return ReviewListingPage.fromJson(payload);
  }

  Future<List<Product>> searchProducts(String query) async {
    final uri = Uri.parse('$_baseUrl/api/v1/products')
        .replace(queryParameters: {'q': query, 'page_size': '20'});
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 8));
    _ensureOk(response);
    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map<String, dynamic> || payload['items'] is! List) {
      throw const FormatException('Unexpected product search response.');
    }
    return (payload['items'] as List)
        .whereType<Map<String, dynamic>>()
        .map(productFromListItem)
        .whereType<Product>()
        .toList(growable: false);
  }

  Future<void> match(int listingId, int productId) async {
    final token = await _accessToken();
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/v1/admin/review/listings/$listingId/match'),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode({'product_id': productId}),
        )
        .timeout(const Duration(seconds: 8));
    _ensureOk(response);
  }

  Future<void> reject(int listingId) async {
    final token = await _accessToken();
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/v1/admin/review/listings/$listingId/reject'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 8));
    _ensureOk(response);
  }

  Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  void _ensureOk(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminReviewException(response.statusCode);
    }
  }
}

int _asInt(Object? value) => _asIntOrNull(value) ?? 0;

int? _asIntOrNull(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '');
}
