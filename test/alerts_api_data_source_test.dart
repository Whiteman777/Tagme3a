import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/features/alerts/data/repositories/alerts_repository_impl.dart';

Product _product() => const Product(
  id: 'rtx-4060',
  backendId: 55,
  name: 'RTX 4060',
  brand: 'NVIDIA',
  category: ProductCategory.gpu,
  tagline: '8GB',
  description: 'Graphics card',
  price: 1000,
  rating: 0,
  reviews: 0,
  stores: 1,
);

Map<String, dynamic> _alertResponse() => {
  'id': 8,
  'product_id': 55,
  'product_slug': 'rtx-4060',
  'product_name': 'RTX 4060',
  'product_name_ar': null,
  'image_url': null,
  'mode': 'target_price',
  'target_price_egp': '950.00',
  'current_price_egp': '1000.00',
  'merchant_key': 'sigma',
  'offer_url': null,
  'drop_percent': 0,
  'last_checked_at': null,
  'is_stale': false,
  'is_active': true,
  'last_notified_at': null,
  'last_notified_price_egp': null,
  'created_at': '2026-12-05T12:00:00Z',
  'updated_at': '2026-12-05T12:00:00Z',
};

void main() {
  test('creates a target alert using the numeric backend product id', () async {
    http.Request? captured;
    final source = AlertsApiDataSource(
      baseUrl: 'http://test.local',
      tokenProvider: () async => 'firebase-token',
      client: MockClient((request) async {
        captured = request;
        return http.Response(jsonEncode(_alertResponse()), 201);
      }),
    );

    final alert = await source.createAlert(_product());

    expect(captured!.url.path, '/api/v1/alerts');
    expect(captured!.headers['authorization'], 'Bearer firebase-token');
    expect(jsonDecode(captured!.body), {
      'product_id': 55,
      'mode': 'target_price',
      'target_price_egp': 950,
    });
    expect(alert.id, '8');
    expect(alert.productId, 'rtx-4060');
    expect(alert.targetPrice, 950);
  });

  test(
    'updates alerts, deletes them, and registers FCM device tokens',
    () async {
      final requests = <http.Request>[];
      final source = AlertsApiDataSource(
        baseUrl: 'http://test.local',
        tokenProvider: () async => 'firebase-token',
        client: MockClient((request) async {
          requests.add(request);
          if (request.method == 'DELETE') return http.Response('', 204);
          if (request.url.path == '/api/v1/device-tokens') {
            return http.Response('{}', 201);
          }
          return http.Response('{}', 200);
        }),
      );

      await source.setActive('8', false);
      await source.deleteAlert('8');
      await source.registerDeviceToken('fcm-token', 'android');

      expect(requests.map((request) => request.method), [
        'PATCH',
        'DELETE',
        'POST',
      ]);
      expect(requests[0].url.path, '/api/v1/alerts/8');
      expect(jsonDecode(requests[0].body), {'is_active': false});
      expect(requests[1].url.path, '/api/v1/alerts/8');
      expect(requests[2].url.path, '/api/v1/device-tokens');
      expect(jsonDecode(requests[2].body), {
        'token': 'fcm-token',
        'platform': 'android',
      });
    },
  );
}
