import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../../../../core/config/api_config.dart';
import '../../../../core/domain/entities/product.dart';
import '../../../../core/domain/entities/price_alert.dart';
import '../../domain/repositories/alerts_repository.dart';

class AlertsApiDataSource {
  AlertsApiDataSource({
    http.Client? client,
    String? baseUrl,
    Future<String?> Function()? tokenProvider,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.baseUrl,
       _tokenProvider = tokenProvider;

  final http.Client _client;
  final String _baseUrl;
  final Future<String?> Function()? _tokenProvider;

  Future<String?> _accessToken() async {
    final provider = _tokenProvider;
    if (provider != null) return provider();
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.getIdToken();
  }

  Future<String> _requireToken() async =>
      await _accessToken() ??
      (throw StateError('Sign in before managing price alerts.'));

  Future<List<PriceAlert>> fetchAlerts() async {
    final idToken = await _accessToken();
    if (idToken == null) return const <PriceAlert>[];

    final response = await _client
        .get(Uri.parse('$_baseUrl/api/v1/alerts'), headers: _headers(idToken))
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Alerts request failed (${response.statusCode}).');
    }

    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! List) {
      throw const FormatException('Unexpected alerts response.');
    }

    return payload
        .whereType<Map<String, dynamic>>()
        .map(_alertFromJson)
        .toList(growable: false);
  }

  Future<PriceAlert> createAlert(Product product) async {
    final productId = product.backendId;
    if (productId == null) {
      throw StateError('This product has no backend catalog identifier.');
    }
    final token = await _requireToken();
    final targetPrice = product.price > 0
        ? (product.price * 0.95).round()
        : null;
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/v1/alerts'),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode({
            'product_id': productId,
            'mode': targetPrice == null ? 'any_drop' : 'target_price',
            if (targetPrice != null) 'target_price_egp': targetPrice,
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 201) {
      throw Exception('Creating price alert failed (${response.statusCode}).');
    }
    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Unexpected alert response.');
    }
    return _alertFromJson(payload);
  }

  Future<void> setActive(String id, bool active) async {
    final token = await _requireToken();
    final response = await _client
        .patch(
          Uri.parse('$_baseUrl/api/v1/alerts/$id'),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode({'is_active': active}),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw Exception('Updating price alert failed (${response.statusCode}).');
    }
  }

  Future<void> deleteAlert(String id) async {
    final token = await _requireToken();
    final response = await _client
        .delete(
          Uri.parse('$_baseUrl/api/v1/alerts/$id'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 204) {
      throw Exception('Deleting price alert failed (${response.statusCode}).');
    }
  }

  Future<void> registerDeviceToken(String token, String platform) async {
    final idToken = await _requireToken();
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/v1/device-tokens'),
          headers: {..._headers(idToken), 'Content-Type': 'application/json'},
          body: jsonEncode({'token': token, 'platform': platform}),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 201) {
      throw Exception(
        'Registering device token failed (${response.statusCode}).',
      );
    }
  }

  Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  PriceAlert _alertFromJson(Map<String, dynamic> json) {
    final currentPrice = _toInt(json['current_price_egp']);
    final targetPrice = _toInt(json['target_price_egp']);
    final name = json['product_name_ar']?.toString().trim();

    return PriceAlert(
      id: json['id'].toString(),
      productId:
          json['product_slug']?.toString() ?? json['product_id'].toString(),
      productName: name?.isNotEmpty == true
          ? name!
          : json['product_name']?.toString() ?? 'unknownProduct',
      imageAsset: json['image_url']?.toString(),
      currentPrice: currentPrice ?? 0,
      targetPrice: targetPrice,
      merchant: json['merchant_key']?.toString() ?? '',
      lastChecked: _formatLastChecked(json['last_checked_at']),
      enabled: json['is_active'] == true,
      dropPercent: (json['drop_percent'] as num?)?.round() ?? 0,
    );
  }

  String _formatLastChecked(Object? value) {
    if (value is! String || value.isEmpty) return 'لم يتم التحقق بعد';
    final time = DateTime.tryParse(value);
    if (time == null) return 'تم التحقق حديثاً';
    final minutes = DateTime.now().difference(time.toLocal()).inMinutes;
    if (minutes < 1) return 'تم التحقق الآن';
    if (minutes < 60) return 'منذ $minutes دقيقة';
    final hours = minutes ~/ 60;
    if (hours < 24) return 'منذ $hours ساعة';
    return 'منذ ${hours ~/ 24} يوم';
  }

  int? _toInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value.toString().split('.').first);
  }
}

class AlertsMockDataSource {
  final List<PriceAlert> _alerts = [];

  Future<List<PriceAlert>> fetchAlerts() async =>
      List<PriceAlert>.unmodifiable(_alerts);

  Future<PriceAlert> createAlert(Product product) async {
    final alert = PriceAlert(
      id: 'mock-${product.id}',
      productId: product.id,
      productName: product.name,
      imageAsset: product.imageAsset,
      currentPrice: product.price,
      targetPrice: product.price > 0 ? (product.price * 0.95).round() : null,
      merchant: product.offers.isEmpty ? '' : product.offers.first.merchant,
      lastChecked: 'الآن',
      enabled: true,
      dropPercent: 0,
    );
    _alerts.removeWhere((item) => item.productId == product.id);
    _alerts.insert(0, alert);
    return alert;
  }

  Future<void> setActive(String id, bool active) async {
    final index = _alerts.indexWhere((item) => item.id == id);
    if (index >= 0) _alerts[index] = _alerts[index].copyWith(enabled: active);
  }

  Future<void> deleteAlert(String id) async {
    _alerts.removeWhere((item) => item.id == id);
  }

  Future<void> registerDeviceToken(String token, String platform) async {}
}

class AlertsRepositoryImpl implements AlertsRepository {
  const AlertsRepositoryImpl(this._dataSource);

  final Object _dataSource;

  @override
  Future<List<PriceAlert>> getAlerts() async {
    if (_dataSource is AlertsApiDataSource) {
      return _dataSource.fetchAlerts();
    }
    if (_dataSource is AlertsMockDataSource) {
      return _dataSource.fetchAlerts();
    }
    throw StateError('Unsupported alerts data source.');
  }

  @override
  Future<PriceAlert> createAlert(Product product) async {
    if (_dataSource is AlertsApiDataSource) {
      return _dataSource.createAlert(product);
    }
    if (_dataSource is AlertsMockDataSource) {
      return _dataSource.createAlert(product);
    }
    throw StateError('Unsupported alerts data source.');
  }

  @override
  Future<void> setActive(String id, bool active) async {
    if (_dataSource is AlertsApiDataSource) {
      return _dataSource.setActive(id, active);
    }
    if (_dataSource is AlertsMockDataSource) {
      return _dataSource.setActive(id, active);
    }
    throw StateError('Unsupported alerts data source.');
  }

  @override
  Future<void> deleteAlert(String id) async {
    if (_dataSource is AlertsApiDataSource) {
      return _dataSource.deleteAlert(id);
    }
    if (_dataSource is AlertsMockDataSource) {
      return _dataSource.deleteAlert(id);
    }
    throw StateError('Unsupported alerts data source.');
  }

  @override
  Future<void> registerDeviceToken(String token, String platform) async {
    if (_dataSource is AlertsApiDataSource) {
      return _dataSource.registerDeviceToken(token, platform);
    }
    if (_dataSource is AlertsMockDataSource) {
      return _dataSource.registerDeviceToken(token, platform);
    }
    throw StateError('Unsupported alerts data source.');
  }
}
