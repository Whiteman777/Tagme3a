import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../../../core/config/api_config.dart';
import '../../../../core/domain/entities/price_alert.dart';
import '../../domain/repositories/alerts_repository.dart';

class AlertsApiDataSource {
  AlertsApiDataSource({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;

  Future<List<PriceAlert>> fetchAlerts() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return const <PriceAlert>[];

    final idToken = await firebaseUser.getIdToken();
    if (idToken == null) return const <PriceAlert>[];

    final response = await _client
        .get(
          Uri.parse('$_baseUrl/api/v1/alerts'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode == 401) return const <PriceAlert>[];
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
          : json['product_name']?.toString() ?? 'منتج',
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

// Kept only for tests/mocks; never used by AppDependencies.live().
class AlertsMockDataSource {
  Future<List<PriceAlert>> fetchAlerts() async => const <PriceAlert>[];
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
}
