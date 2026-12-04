import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tagme3a/features/finder/data/services/finder_api_client.dart';
import 'package:tagme3a/features/finder/domain/entities/finder_request.dart';

FinderApiClient _clientReturning(
  Map<String, dynamic> payload, {
  void Function(http.Request request)? onRequest,
  int statusCode = 200,
}) {
  return FinderApiClient(
    baseUrl: 'http://test.local',
    client: MockClient((request) async {
      onRequest?.call(request);
      return http.Response(
        jsonEncode(payload),
        statusCode,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
}

void main() {
  group('FinderApiClient', () {
    test('requests laptop recommendations and parses the payload', () async {
      http.Request? captured;
      final client = _clientReturning({
        'recommendations': [
          {
            'product_id': 7,
            'name': 'Lenovo LOQ 15IRX9',
            'brand': 'Lenovo',
            'price_egp': '55999.00',
            'score': 87.6,
            'merchant_key': 'sigma',
            'offer_url': 'https://sigma.example/loq',
            'spec_coverage': 0.82,
            'reasons': ['أداء قوي مقابل السعر'],
            'warnings': <String>[],
            'breakdown': [
              {'label': 'المعالج', 'raw': 'Intel Core i7-13650HX'},
              {'label': 'كارت الشاشة', 'raw': 'RTX 4060 8GB'},
            ],
          },
        ],
      }, onRequest: (request) => captured = request);

      final result = await client.recommend(
        const FinderRequest(
          budget: 60000,
          device: FinderDevice.laptop,
          usages: [FinderUsage.gaming, FinderUsage.programming],
        ),
      );

      expect(captured, isNotNull);
      expect(captured!.method, 'GET');
      expect(captured!.url.path, '/api/v1/laptops/recommend');
      expect(captured!.url.queryParameters['budget'], '60000');
      expect(captured!.url.queryParameters['use_case'], 'gaming');
      expect(captured!.url.queryParameters['limit'], '3');

      expect(result.fromBackend, isTrue);
      expect(result.laptops, hasLength(1));
      final laptop = result.laptops.single;
      expect(laptop.name, 'Lenovo LOQ 15IRX9');
      expect(laptop.brand, 'Lenovo');
      expect(laptop.priceEgp, 55999);
      expect(laptop.matchPercent, 88);
      expect(laptop.merchantKey, 'sigma');
      expect(laptop.specs, hasLength(2));
      expect(laptop.specs.first, 'المعالج: Intel Core i7-13650HX');
      expect(laptop.reasons, ['أداء قوي مقابل السعر']);
    });

    test('posts the desktop budget and parses compatible builds', () async {
      http.Request? captured;
      final client = _clientReturning({
        'builds': [
          {
            'total_egp': '72500.00',
            'compatible': true,
            'complete': true,
            'estimated_load_w': 420,
            'recommended_psu_w': 600,
            'score': 93.2,
            'issues': <String>[],
            'components': [
              {
                'category': 'cpu',
                'name': 'Intel Core i5-13400F',
                'brand': 'Intel',
                'model': 'i5-13400F',
                'price_egp': '9500.00',
                'merchant_key': 'compumarts',
              },
              {
                'category': 'gpu',
                'name': 'RTX 4060 8GB',
                'brand': 'NVIDIA',
                'price_egp': '19000.00',
              },
            ],
          },
        ],
      }, onRequest: (request) => captured = request);

      final result = await client.recommend(
        const FinderRequest(
          budget: 70000,
          device: FinderDevice.desktop,
          usages: [FinderUsage.threeD],
        ),
      );

      expect(captured, isNotNull);
      expect(captured!.method, 'POST');
      expect(captured!.url.path, '/api/v1/builder/optimize');
      final body = jsonDecode(captured!.body) as Map<String, dynamic>;
      expect(body['budget_egp'], 70000);
      expect(body['use_case'], '3d');
      expect(body['max_results'], 3);

      expect(result.fromBackend, isTrue);
      expect(result.builds, hasLength(1));
      final build = result.builds.single;
      expect(build.totalEgp, 72500);
      expect(build.compatible, isTrue);
      expect(build.estimatedLoadW, 420);
      expect(build.recommendedPsuW, 600);
      expect(build.overBudgetBy, 2500);
      expect(build.components, hasLength(2));
      expect(build.components.first.slotLabel, 'المعالج');
      expect(build.components.last.slotLabel, 'كارت الشاشة');
    });

    test('throws on a non-2xx response', () async {
      final client = _clientReturning({}, statusCode: 503);

      expect(
        () => client.recommend(
          const FinderRequest(
            device: FinderDevice.laptop,
            usages: [FinderUsage.daily],
          ),
        ),
        throwsA(isA<FinderApiException>()),
      );
    });
  });
}
