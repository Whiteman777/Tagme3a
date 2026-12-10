import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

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
    this.language,
    this.languageProvider,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;
  final String? language;
  final Future<String?> Function()? languageProvider;
  final Duration timeout;
  Future<Map<String, String>> get _headers async {
    final preferred =
        language ??
        await languageProvider?.call() ??
        PlatformDispatcher.instance.locale.languageCode;
    return {
      'Accept': 'application/json',
      'Accept-Language': preferred.toLowerCase().startsWith('ar') ? 'ar' : 'en',
    };
  }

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
        'priority': request.priorityWireValue,
        if (request.ramGb case final ramGb?) 'ram_gb': '$ramGb',
        if (request.storageGb case final storageGb?) 'storage_gb': '$storageGb',
        if (request.gpuPreferenceWireValue case final gpu?)
          'gpu_preference': gpu,
        if (request.screenSizeWireValue case final screen?)
          'screen_size': screen,
        if (request.brand case final brand?) 'brand': brand,
      },
    );
    final response = await _client
        .get(uri, headers: await _headers)
        .timeout(timeout);
    _ensureOk(response);

    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Unexpected laptop response.');
    }
    final laptops = _parseLaptops(payload);
    return FinderResult(
      request: request,
      laptops: laptops,
      fromBackend: true,
      lowerBudgetEgp: _toInt(payload['lower_budget_egp']),
      upperBudgetEgp: _toInt(payload['upper_budget_egp']),
      minimumBudgetEgp: _toInt(payload['minimum_budget_egp']),
    );
  }

  Future<FinderResult> _optimizeDesktop(FinderRequest request) async {
    final uri = Uri.parse('$_baseUrl/api/v1/builder/optimize');
    final response = await _client
        .post(
          uri,
          headers: {...await _headers, 'Content-Type': 'application/json'},
          body: jsonEncode({
            'budget_egp': request.budget,
            'use_case': request.primaryUseCase.wireValue,
            'priority': request.priorityWireValue,
            if (request.ramGb case final ramGb?) 'ram_gb': ramGb,
            if (request.storageGb case final storageGb?)
              'storage_gb': storageGb,
            if (request.gpuPreferenceWireValue case final gpu?)
              'gpu_preference': gpu,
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
    final lower =
        _toInt(payload['lower_budget_egp']) ??
        _closestBuildPrice(builds, request.budget, lower: true);
    final upper =
        _toInt(payload['upper_budget_egp']) ??
        _closestBuildPrice(builds, request.budget, lower: false);
    return FinderResult(
      request: request,
      builds: builds,
      fromBackend: true,
      lowerBudgetEgp: lower,
      upperBudgetEgp: upper,
      minimumBudgetEgp:
          _toInt(payload['minimum_budget_egp']) ??
          (builds.isEmpty
              ? null
              : builds
                    .map((build) => build.totalEgp)
                    .reduce((a, b) => a < b ? a : b)),
    );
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
      imageUrl: _string(json['image_url'] ?? json['imageUrl']),
      specCoverage: _toDouble(json['spec_coverage']),
      specs: specs,
      reasons: _stringList(json['reasons']),
      warnings: _stringList(json['warnings']),
      explanation: _string(json['explanation']) ?? '',
      explanationSource: _string(json['explanation_source']) ?? 'deterministic',
      sources: _parseSources(json['sources'], fallbackUrl: json['offer_url']),
    );
  }

  List<FinderBuild> _parseBuilds(
    Map<String, dynamic> payload,
    FinderRequest request,
  ) {
    final rows = payload['builds'];
    if (rows is! List) return const [];
    final caseBuilds = <FinderBuild>[];
    final caseBuildIndexes = <String, int>{};
    for (final json in rows.whereType<Map<String, dynamic>>()) {
      final build = _buildFromJson(json, request);
      if (build == null) continue;

      final identity = _buildIdentity(build);
      final existingIndex = caseBuildIndexes[identity];
      if (existingIndex == null) {
        caseBuildIndexes[identity] = caseBuilds.length;
        caseBuilds.add(build);
        continue;
      }

      final existing = caseBuilds[existingIndex];
      final currentCase = _caseComponent(existing.components);
      final alternativeCase = _caseComponent(build.components);
      if (currentCase == null || alternativeCase == null) continue;

      final knownCases = {
        _componentIdentity(currentCase),
        ...existing.caseAlternatives.map(_componentIdentity),
      };
      if (knownCases.add(_componentIdentity(alternativeCase))) {
        caseBuilds[existingIndex] = existing.copyWith(
          caseAlternatives: [...existing.caseAlternatives, alternativeCase],
        );
      }
    }

    final builds = <FinderBuild>[];
    final gpuBuildIndexes = <String, int>{};
    for (final build in caseBuilds) {
      final identity = _gpuBuildIdentity(build);
      final existingIndex = gpuBuildIndexes[identity];
      if (existingIndex == null) {
        gpuBuildIndexes[identity] = builds.length;
        builds.add(build);
        continue;
      }

      final existing = builds[existingIndex];
      final currentGpu = _gpuComponent(existing.components);
      final alternativeGpu = _gpuComponent(build.components);
      if (currentGpu == null || alternativeGpu == null) continue;

      final knownGpus = {
        _componentIdentity(currentGpu),
        ...existing.gpuAlternatives
            .map((alternative) => _gpuComponent(alternative.components))
            .whereType<FinderComponent>()
            .map(_componentIdentity),
      };
      if (knownGpus.add(_componentIdentity(alternativeGpu))) {
        builds[existingIndex] = existing.copyWith(
          gpuAlternatives: [...existing.gpuAlternatives, build],
        );
      }
    }
    return List<FinderBuild>.unmodifiable(builds);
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
            imageUrl: _string(row['image_url'] ?? row['imageUrl']),
            specs: _stringMap(row['specs']),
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
        final code = _string(row['code']);
        if (code != null && code.isNotEmpty) {
          final components = row['components'];
          final component = components is List && components.isNotEmpty
              ? _string(components.first)
              : null;
          issues.add(component == null ? code : '$code|$component');
          continue;
        }
        final message = _string(row['message']);
        if (message != null && message.isNotEmpty) issues.add(message);
      }
    }
    final sources = _parseSources(json['sources']);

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
      explanation: _string(json['explanation']) ?? '',
      explanationSource: _string(json['explanation_source']) ?? 'deterministic',
      sources: sources.isNotEmpty
          ? sources
          : _parseSources([
              for (final component in components)
                if (component.offerUrl case final url?)
                  {
                    'id': 'product:${component.productId ?? component.name}',
                    'label': component.merchantKey ?? 'Merchant offer',
                    'url': url,
                  },
            ]),
    );
  }
}

List<FinderSource> _parseSources(Object? value, {Object? fallbackUrl}) {
  final sources = <FinderSource>[];
  if (value is List) {
    for (final row in value.whereType<Map<String, dynamic>>()) {
      final url = _safeHttpUrl(row['url']);
      if (url == null) continue;
      sources.add(
        FinderSource(
          id: _string(row['id']) ?? url,
          label: _string(row['label']) ?? 'Merchant offer',
          url: url,
        ),
      );
    }
  }
  if (sources.isEmpty) {
    final url = _safeHttpUrl(fallbackUrl);
    if (url != null) {
      sources.add(FinderSource(id: url, label: 'Merchant offer', url: url));
    }
  }
  return List.unmodifiable(sources);
}

String? _safeHttpUrl(Object? raw) {
  final text = _string(raw);
  if (text == null) return null;
  final uri = Uri.tryParse(text);
  if (uri == null ||
      !{'http', 'https'}.contains(uri.scheme.toLowerCase()) ||
      uri.host.isEmpty) {
    return null;
  }
  return uri.toString();
}

String _buildIdentity(FinderBuild build) {
  final hasCase = build.components.any((component) => _isCase(component.slot));
  final components = build.components
      .where((component) => hasCase ? !_isCase(component.slot) : true)
      .map(_componentIdentity)
      .toList();
  if (!hasCase) components.add(jsonEncode(['case', 'missing']));
  components.sort();
  return jsonEncode(components);
}

String _gpuBuildIdentity(FinderBuild build) {
  final hasGpu = build.components.any((component) => _isGpu(component.slot));
  final components = build.components
      .where((component) => hasGpu ? !_isGpu(component.slot) : true)
      .map(_componentIdentity)
      .toList();
  if (!hasGpu) components.add(jsonEncode(['gpu', 'missing']));
  components.sort();
  return jsonEncode(components);
}

FinderComponent? _caseComponent(List<FinderComponent> components) {
  for (final component in components) {
    if (_isCase(component.slot)) return component;
  }
  return null;
}

FinderComponent? _gpuComponent(List<FinderComponent> components) {
  for (final component in components) {
    if (_isGpu(component.slot)) return component;
  }
  return null;
}

bool _isCase(String slot) => slot == 'case' || slot == 'pc_case';

bool _isGpu(String slot) => slot == 'gpu';

String _componentIdentity(FinderComponent component) {
  final productId = component.productId;
  if (productId != null) return jsonEncode([component.slot, productId]);
  return jsonEncode([
    component.slot,
    component.brand,
    component.name,
    component.model,
    component.priceEgp,
    component.merchantKey,
    component.offerUrl,
  ]);
}

int? _closestBuildPrice(
  List<FinderBuild> builds,
  int budget, {
  required bool lower,
}) {
  final prices = builds
      .map((build) => build.totalEgp)
      .where((price) => lower ? price < budget : price > budget);
  if (!prices.isNotEmpty) return null;
  return lower
      ? prices.reduce((a, b) => a > b ? a : b)
      : prices.reduce((a, b) => a < b ? a : b);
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

Map<String, String> _stringMap(Object? value) {
  if (value is! Map) return const {};
  return Map.unmodifiable({
    for (final entry in value.entries)
      if (entry.value != null) entry.key.toString(): entry.value.toString(),
  });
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
