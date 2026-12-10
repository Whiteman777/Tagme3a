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
  String? language,
}) {
  return FinderApiClient(
    baseUrl: 'http://test.local',
    language: language,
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
      final client = _clientReturning(
        {
          'lower_budget_egp': '48900',
          'upper_budget_egp': '89900',
          'minimum_budget_egp': '37900',
          'recommendations': [
            {
              'product_id': 7,
              'name': 'Lenovo LOQ 15IRX9',
              'brand': 'Lenovo',
              'price_egp': '55999.00',
              'score': 87.6,
              'merchant_key': 'sigma',
              'offer_url': 'https://sigma.example/loq',
              'image_url': 'https://images.example.test/loq.jpg',
              'explanation': 'The graphics fit this workload.',
              'explanation_source': 'ai',
              'sources': [
                {
                  'id': 'product:7',
                  'label': 'sigma',
                  'url': 'https://sigma.example/loq',
                },
                {'id': 'invalid', 'label': 'bad', 'url': 'javascript:alert(1)'},
              ],
              'spec_coverage': 0.82,
              'reasons': ['أداء قوي مقابل السعر'],
              'warnings': <String>[],
              'breakdown': [
                {'label': 'المعالج', 'raw': 'Intel Core i7-13650HX'},
                {'label': 'كارت الشاشة', 'raw': 'RTX 4060 8GB'},
              ],
            },
          ],
        },
        onRequest: (request) => captured = request,
        language: 'ar',
      );

      final result = await client.recommend(
        const FinderRequest(
          budget: 60000,
          device: FinderDevice.laptop,
          usages: [FinderUsage.gaming, FinderUsage.programming],
          priority: FinderPriority.portability,
          ram: '16 GB',
          storage: '1 TB SSD',
          gpu: 'Integrated graphics',
          screen: '13–14 inches',
          brand: 'Lenovo',
        ),
      );

      expect(captured, isNotNull);
      expect(captured!.method, 'GET');
      expect(captured!.headers['accept-language'], 'ar');
      expect(captured!.url.path, '/api/v1/laptops/recommend');
      expect(captured!.url.queryParameters['budget'], '60000');
      expect(captured!.url.queryParameters['use_case'], 'gaming');
      expect(captured!.url.queryParameters['limit'], '3');
      expect(captured!.url.queryParameters['priority'], 'portability');
      expect(captured!.url.queryParameters['ram_gb'], '16');
      expect(captured!.url.queryParameters['storage_gb'], '1024');
      expect(captured!.url.queryParameters['gpu_preference'], 'integrated');
      expect(captured!.url.queryParameters['screen_size'], '13-14');
      expect(captured!.url.queryParameters['brand'], 'Lenovo');
      expect(
        captured!.url.queryParameters.containsKey('local_warranty'),
        isFalse,
      );
      expect(
        captured!.url.queryParameters.containsKey('pickup_or_shipping'),
        isFalse,
      );

      expect(result.fromBackend, isTrue);
      expect(result.laptops, hasLength(1));
      expect(result.lowerBudgetEgp, 48900);
      expect(result.upperBudgetEgp, 89900);
      expect(result.minimumBudgetEgp, 37900);
      final laptop = result.laptops.single;
      expect(laptop.name, 'Lenovo LOQ 15IRX9');
      expect(laptop.brand, 'Lenovo');
      expect(laptop.priceEgp, 55999);
      expect(laptop.fitScore, 88);
      expect(laptop.merchantKey, 'sigma');
      expect(laptop.imageUrl, 'https://images.example.test/loq.jpg');
      expect(laptop.specCoverage, 0.82);
      expect(laptop.specs, hasLength(2));
      expect(laptop.specs.first, 'المعالج: Intel Core i7-13650HX');
      expect(laptop.reasons, ['أداء قوي مقابل السعر']);
      expect(laptop.explanation, 'The graphics fit this workload.');
      expect(laptop.explanationSource, 'ai');
      expect(laptop.sources, hasLength(1));
      expect(laptop.sources.single.url, 'https://sigma.example/loq');
    });

    test(
      'accepts a slow backend response within the explanation timeout budget',
      () async {
        final client = FinderApiClient(
          baseUrl: 'http://test.local',
          client: MockClient((_) async {
            await Future<void>.delayed(const Duration(seconds: 6));
            return http.Response(
              jsonEncode({'recommendations': <Object>[]}),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );

        final result = await client.recommend(
          const FinderRequest(
            budget: 60000,
            device: FinderDevice.laptop,
            usages: [FinderUsage.gaming],
          ),
        );

        expect(result.fromBackend, isTrue);
        expect(result.laptops, isEmpty);
      },
      timeout: const Timeout(Duration(seconds: 12)),
    );

    test('posts the desktop budget and parses compatible builds', () async {
      http.Request? captured;
      final client = _clientReturning({
        'lower_budget_egp': '60000',
        'upper_budget_egp': '80000',
        'minimum_budget_egp': '42000',
        'builds': [
          {
            'total_egp': '72500.00',
            'compatible': true,
            'complete': true,
            'explanation': 'The selected components pass compatibility checks.',
            'explanation_source': 'deterministic',
            'sources': [
              {
                'id': 'product:2',
                'label': 'compumarts',
                'url': 'https://compumarts.example/cpu',
              },
            ],
            'estimated_load_w': 420,
            'recommended_psu_w': 600,
            'score': 93.2,
            'issues': [
              {
                'code': 'MISSING_COMPONENT',
                'message': 'A gpu component is required.',
                'components': ['gpu'],
              },
              {
                'code': 'RAM_CAPACITY_FALLBACK',
                'message':
                    'Requested 128 GB RAM is unavailable; using 96 GB instead.',
                'components': ['ram'],
              },
            ],
            'components': [
              {
                'category': 'cpu',
                'name': 'Intel Core i5-13400F',
                'brand': 'Intel',
                'model': 'i5-13400F',
                'price_egp': '9500.00',
                'merchant_key': 'compumarts',
                'image_url': 'https://images.example.test/i5.jpg',
                'specs': {'socket': 'LGA1700', 'tdp': '65 W'},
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
          priority: FinderPriority.maximumPerformance,
          ram: '8 GB',
          storage: '512 GB SSD',
          gpu: 'AMD Radeon RX',
        ),
      );

      expect(captured, isNotNull);
      expect(captured!.method, 'POST');
      expect(captured!.url.path, '/api/v1/builder/optimize');
      final body = jsonDecode(captured!.body) as Map<String, dynamic>;
      expect(body['budget_egp'], 70000);
      expect(body['use_case'], '3d');
      expect(body['priority'], 'maximum_performance');
      expect(body['ram_gb'], 8);
      expect(body['storage_gb'], 512);
      expect(body['gpu_preference'], 'amd');
      expect(body.containsKey('local_warranty'), isFalse);
      expect(body.containsKey('pickup_or_shipping'), isFalse);
      expect(body['max_results'], 3);

      expect(result.fromBackend, isTrue);
      expect(result.builds, hasLength(1));
      expect(result.lowerBudgetEgp, 60000);
      expect(result.upperBudgetEgp, 80000);
      expect(result.minimumBudgetEgp, 42000);
      final build = result.builds.single;
      expect(build.totalEgp, 72500);
      expect(build.compatible, isTrue);
      expect(build.estimatedLoadW, 420);
      expect(build.recommendedPsuW, 600);
      expect(build.overBudgetBy, 2500);
      expect(build.issues, [
        'MISSING_COMPONENT|gpu',
        'RAM_CAPACITY_FALLBACK|ram',
      ]);
      expect(build.components, hasLength(2));
      expect(build.explanation, contains('compatibility'));
      expect(build.sources.single.label, 'compumarts');
      expect(
        build.components.first.imageUrl,
        'https://images.example.test/i5.jpg',
      );
      expect(build.components.first.specs['socket'], 'LGA1700');
      expect(build.components.first.slotLabel, 'المعالج');
      expect(build.components.last.slotLabel, 'كارت الشاشة');
    });

    test(
      'groups case and GPU variants while preserving each selectable build',
      () async {
        Map<String, dynamic> build(
          int caseId,
          String caseName, {
          int gpuId = 25,
        }) => {
          'total_egp': '112947.00',
          'compatible': true,
          'complete': true,
          'components': [
            {
              'category': 'cpu',
              'product_id': 149,
              'name': 'Ryzen 9',
              'brand': 'AMD',
              'price_egp': '18799.00',
            },
            {
              'category': 'gpu',
              'product_id': gpuId,
              'name': 'RTX 3050 $gpuId',
              'brand': 'NVIDIA',
              'price_egp': '16499.00',
            },
            {
              'category': 'case',
              'product_id': caseId,
              'name': caseName,
              'brand': 'Darkflash',
              'price_egp': '1999.00',
            },
          ],
        };

        final client = _clientReturning({
          'builds': [
            build(97, 'A290'),
            {
              ...build(97, 'A290'),
              'components': build(97, 'A290')['components']!.reversed.toList(),
            },
            build(98, 'D275M'),
            build(97, 'A290', gpuId: 26),
            build(99, 'C275M', gpuId: 26),
          ],
        });

        final result = await client.recommend(
          const FinderRequest(
            budget: 115000,
            device: FinderDevice.desktop,
            usages: [FinderUsage.programming],
          ),
        );

        expect(result.builds, hasLength(1));
        expect(
          result.builds.first.components
              .singleWhere((component) => component.slot == 'case')
              .productId,
          97,
        );
        expect(
          result.builds.first.caseAlternatives.map(
            (component) => component.productId,
          ),
          [98],
        );
        expect(result.builds.first.gpuAlternatives, hasLength(1));
        expect(
          result.builds.first.gpuAlternatives.single.components
              .singleWhere((component) => component.slot == 'gpu')
              .productId,
          26,
        );
        expect(
          result.builds.first.gpuAlternatives.single.caseAlternatives.map(
            (component) => component.productId,
          ),
          [99],
        );
      },
    );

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
