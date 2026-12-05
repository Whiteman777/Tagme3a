import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/config/api_config.dart';
import '../../domain/entities/finder_request.dart';
import '../../domain/entities/finder_result.dart';

/// Thin HTTP client for the FastAPI recommender endpoints.
///
/// - Laptops: `GET /api/v1/laptops/recommend`
/// - Desktops: `POST /api/v1/builder/optimize`
class FinderApiClient {
  FinderApiClient({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 5),
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;

  Future<FinderResult> recommend(FinderRequest request) async {
    final device = request.device ?? FinderDevice.desktop;
    return switch (device) {
      FinderDevice.laptop => _recommendLaptops(request),
      FinderDevice.desktop => _optimizeDesktop(request),
    };
  }

  Future<FinderResult> _recommendLaptops(FinderRequest request) async {
    final uri = Uri.parse('$_baseUrl/api/v1/laptops/recommend').replace(
      queryParameters: {
        'use_case': request.primaryUseCase.wireValue,
        'budget': '${request.budget}',
        'limit': '3',
      },
    );
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(timeout);
    _ensureOk(response);

    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Unexpected laptop response.');
    }
    final laptops = _parseLaptops(payload);
    return FinderResult(request: request, laptops: laptops, fromBackend: true);
  }

  Future<FinderResult> _optimizeDesktop(FinderRequest request) async {
    final uri = Uri.parse('$_baseUrl/api/v1/builder/optimize');
    final response = await _client
        .post(
          uri,
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'budget_egp': request.budget,
            'use_case': request.primaryUseCase.wireValue,
            'max_results': 3,
          }),
        )
        .timeout(timeout);
    _ensureOk(response);

    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Unexpected builder response.');
    }
    final builds = _parseBuilds(payload, request);
    return FinderResult(request: request, builds: builds, fromBackend: true);
  }

  void _ensureOk(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FinderApiException(
        'Backend returned ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
  }

  List<FinderLaptop> _parseLaptops(Map<String, dynamic> payload) {
    final rows = payload['recommendations'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map<String, dynamic>>()
        .map(_laptopFromJson)
        .whereType<FinderLaptop>()
        .toList(growable: false);
  }

  FinderLaptop? _laptopFromJson(Map<String, dynamic> json) {
    final name = _string(json['name']);
    if (name == null) return null;

    final breakdown = json['breakdown'];
    final specs = <String>[];
    if (breakdown is List) {
      for (final row in breakdown.whereType<Map<String, dynamic>>()) {
        final raw = _string(row['raw']);
        if (raw == null || raw.isEmpty) continue;
        final label = _string(row['label']);
        specs.add(label == null ? raw : '$label: $raw');
        if (specs.length == 4) break;
      }
    }

    return FinderLaptop(
      id: '${json['product_id'] ?? json['slug'] ?? name}',
      name: name,
      brand: _string(json['brand']) ?? '—',
      priceEgp: _toInt(json['price_egp']) ?? 0,
      score: _toDouble(json['score']) ?? 0,
      merchantKey: _string(json['merchant_key']),
      offerUrl: _string(json['offer_url']),
      specCoverage: _toDouble(json['spec_coverage']),
      specs: specs,
      reasons: _stringList(json['reasons']),
      warnings: _stringList(json['warnings']),
    );
  }

  List<FinderBuild> _parseBuilds(
    Map<String, dynamic> payload,
    FinderRequest request,
  ) {
    final rows = payload['builds'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map<String, dynamic>>()
        .map((json) => _buildFromJson(json, request))
        .whereType<FinderBuild>()
        .toList(growable: false);
  }

  FinderBuild? _buildFromJson(
    Map<String, dynamic> json,
    FinderRequest request,
  ) {
    final components = <FinderComponent>[];
    final rawComponents = json['components'];
    if (rawComponents is List) {
      for (final row in rawComponents.whereType<Map<String, dynamic>>()) {
        final name = _string(row['name']);
        if (name == null) continue;
        components.add(
          FinderComponent(
            slot: _string(row['category']) ?? 'component',
            name: name,
            brand: _string(row['brand']) ?? '—',
            productId: _toInt(row['product_id']),
            model: _string(row['model']),
            priceEgp: _toInt(row['price_egp']),
            merchantKey: _string(row['merchant_key']),
            offerUrl: _string(row['offer_url']),
          ),
        );
      }
    }
    if (components.isEmpty) return null;

    final total = _toInt(json['total_egp']) ?? 0;
    final issues = <String>[];
    final rawIssues = json['issues'];
    if (rawIssues is List) {
      for (final row in rawIssues.whereType<Map<String, dynamic>>()) {
        final message = _string(row['message']);
        if (message != null && message.isNotEmpty) issues.add(message);
      }
    }

    return FinderBuild(
      components: components,
      totalEgp: total,
      compatible: json['compatible'] == true,
      complete: json['complete'] == true,
      estimatedLoadW: _toInt(json['estimated_load_w']),
      recommendedPsuW: _toInt(json['recommended_psu_w']),
      score: _toDouble(json['score']),
      issues: issues,
      overBudgetBy: total > request.budget ? total - request.budget : 0,
    );
  }
}

class FinderApiException implements Exception {
  const FinderApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'FinderApiException: $message';
}

String? _string(Object? value) {
  if (value == null) return null;
  if (value is String) return value;
  return value.toString();
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  return value.whereType<String>().toList(growable: false);
}

int? _toInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  final text = value.toString();
  final asInt = int.tryParse(text);
  if (asInt != null) return asInt;
  return double.tryParse(text)?.round();
}

double? _toDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}
