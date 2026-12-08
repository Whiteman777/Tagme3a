import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart' as intl;
import 'package:tagme3a/core/data/store_api_client.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';

StoreApiClient _clientReturning(
  Object payload, {
  void Function(http.Request request)? onRequest,
  int statusCode = 200,
}) {
  return StoreApiClient(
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

Map<String, dynamic> _row(String slug, String category) => {
  'slug': slug,
  'category': category,
  'brand': 'Brand',
  'name': slug,
  'lowest_price_egp': '1000.00',
  'merchant_count': 1,
};

void main() {
  group('StoreApiClient', () {
    final originalLocale = intl.Intl.defaultLocale;

    setUp(() => intl.Intl.defaultLocale = 'en');
    tearDown(() => intl.Intl.defaultLocale = originalLocale);

    test('loads the catalog, maps rows and skips unknown categories', () async {
      http.Request? captured;
      final client = _clientReturning({
        'items': [
          {
            'id': 1,
            'slug': 'ryzen-5-7600',
            'category': 'cpu',
            'brand': 'AMD',
            'model': 'Ryzen 5 7600',
            'name': 'AMD Ryzen 5 7600',
            'name_ar': 'إيه إم دي رايزن 5 7600',
            'image_url': null,
            'lowest_price_egp': '8900.00',
            'highest_price_egp': '9345.00',
            'price_spread_egp': '445.00',
            'merchant_count': 4,
            'last_verified_at': '2026-12-01T10:00:00Z',
            'is_stale': false,
          },
          {
            'id': 2,
            'slug': 'gaming-mouse',
            'category': 'peripheral',
            'brand': 'Logitech',
            'model': 'G502',
            'name': 'Logitech G502',
            'merchant_count': 1,
          },
          {
            'id': 3,
            'slug': 'gaming-desktop',
            'category': 'prebuilt',
            'brand': 'HP',
            'name': 'HP Omen Gaming Desktop',
            'lowest_price_egp': '120000.00',
            'merchant_count': 1,
          },
        ],
        'total': 3,
        'page': 1,
        'page_size': 100,
      }, onRequest: (request) => captured = request);

      final products = await client.fetchProducts();

      expect(captured, isNotNull);
      expect(captured!.url.path, '/api/v1/products');
      expect(captured!.url.queryParameters['page_size'], '100');
      expect(captured!.url.queryParameters['sort'], 'popularity');

      expect(products, hasLength(2));
      expect(products.last.category, ProductCategory.prebuilt);
      final product = products.first;
      expect(product.id, 'ryzen-5-7600');
      expect(product.backendId, 1);
      expect(product.name, 'AMD Ryzen 5 7600');
      expect(product.category, ProductCategory.cpu);
      expect(product.price, 8900);
      expect(product.highestPrice, 9345);
      expect(product.priceSpread, 445);
      expect(product.oldPrice, isNull);
      expect(product.stores, 4);
      expect(product.inStock, isTrue);
      expect(
        product.badges,
        containsAll(['productBadgeInStock', 'productBadgeVerifiedPrice']),
      );
      expect(product.offers, isEmpty);
    });

    test('loads detail offers, specs and price history', () async {
      final client = _clientReturning({
        'id': 1,
        'slug': 'ryzen-5-7600',
        'category': 'cpu',
        'brand': 'AMD',
        'model': 'Ryzen 5 7600',
        'name': 'AMD Ryzen 5 7600',
        'name_ar': 'إيه إم دي رايزن 5 7600',
        'description': null,
        'specs': {'socket': 'AM5', 'cores': 6, 'tdp': 65},
        'lowest_price_egp': '8900.00',
        'highest_price_egp': '9100.00',
        'price_spread_egp': '200.00',
        'merchant_count': 2,
        'last_verified_at': '2026-12-01T10:00:00Z',
        'is_stale': false,
        'best_offer': {
          'id': 10,
          'price_egp': '8900.00',
          'in_stock': true,
          'url': 'https://sigma.example/ryzen',
          'last_seen_at': '2026-12-01T10:00:00Z',
          'merchant': {
            'id': 1,
            'key': 'sigma',
            'name': 'Sigma Computer',
            'name_ar': 'سيجما كمبيوتر',
            'base_url': 'https://sigma.example',
            'is_active': true,
          },
        },
        'offers': [
          {
            'id': 11,
            'price_egp': '9100.00',
            'in_stock': true,
            'url': 'https://2b.example/ryzen',
            'last_seen_at': '2026-11-30T09:00:00Z',
            'merchant': {
              'id': 2,
              'key': '2b',
              'name': '2B',
              'name_ar': 'توبي',
              'base_url': 'https://2b.example',
              'is_active': true,
            },
          },
          {
            'id': 10,
            'price_egp': '8900.00',
            'in_stock': true,
            'url': 'https://sigma.example/ryzen',
            'last_seen_at': '2026-12-01T10:00:00Z',
            'merchant': {
              'id': 1,
              'key': 'sigma',
              'name': 'Sigma Computer',
              'name_ar': 'سيجما كمبيوتر',
              'base_url': 'https://sigma.example',
              'is_active': true,
            },
          },
        ],
        'price_history': [
          {
            'price_egp': '9250.00',
            'in_stock': true,
            'captured_at': '2026-12-01T00:00:00Z',
          },
          {
            'price_egp': '8900.00',
            'in_stock': true,
            'captured_at': '2026-11-28T00:00:00Z',
          },
        ],
      });

      final product = await client.fetchProduct('ryzen-5-7600');

      expect(product.id, 'ryzen-5-7600');
      expect(product.backendId, 1);
      expect(product.name, 'AMD Ryzen 5 7600');
      expect(product.price, 8900);
      expect(product.highestPrice, 9100);
      expect(product.priceSpread, 200);
      expect(product.highlights, [
        'المقبس: AM5',
        'الأنوية: 6',
        'الاستهلاك: 65 W',
      ]);
      expect(product.tagline, 'AM5 • 6 • 65 W');
      expect(product.specs, {'socket': 'AM5', 'cores': '6', 'tdp': '65 W'});

      expect(product.offers, hasLength(2));
      expect(product.offers.first.merchant, 'Sigma Computer');
      expect(product.offers.first.merchantKey, 'sigma');
      expect(product.offers.first.isBest, isTrue);
      expect(product.offers.first.price, 8900);
      expect(product.offers.first.url, 'https://sigma.example/ryzen');
      expect(product.offers.last.merchantKey, '2b');
      expect(product.stores, 2);

      expect(product.priceHistory.map((point) => point.price), [8900, 9250]);
      expect(product.low30d, 8900);
      expect(product.high30d, 9250);
      expect(product.change30dPercent, 4);
    });

    test(
      'uses Arabic component and merchant names in the Arabic locale',
      () async {
        intl.Intl.defaultLocale = 'ar_EG';
        final client = _clientReturning({
          'id': 1,
          'slug': 'ryzen-5-7600',
          'category': 'cpu',
          'brand': 'AMD',
          'name': 'AMD Ryzen 5 7600',
          'name_ar': 'إيه إم دي رايزن 5 7600',
          'lowest_price_egp': '8900.00',
          'merchant_count': 1,
          'best_offer': {'id': 10},
          'offers': [
            {
              'id': 10,
              'price_egp': '8900.00',
              'in_stock': true,
              'last_seen_at': '2026-12-01T10:00:00Z',
              'merchant': {
                'name': 'Sigma Computer',
                'name_ar': 'سيجما كمبيوتر',
              },
            },
          ],
        });

        final product = await client.fetchProduct('ryzen-5-7600');

        expect(product.name, 'إيه إم دي رايزن 5 7600');
        expect(product.offers.single.merchant, 'سيجما كمبيوتر');
      },
    );

    test('follows pagination until the reported total is fetched', () async {
      final requestedPages = <String>[];
      final client = StoreApiClient(
        baseUrl: 'http://test.local',
        client: MockClient((request) async {
          final page = request.url.queryParameters['page'] ?? '1';
          requestedPages.add(page);
          final items = page == '1'
              ? [_row('ryzen-5-7600', 'cpu'), _row('b650m-k', 'motherboard')]
              : [_row('ddr5-16g', 'ram')];
          return http.Response(
            jsonEncode({
              'items': items,
              'total': 3,
              'page': int.parse(page),
              'page_size': 2,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final products = await client.fetchProducts(pageSize: 2);

      expect(requestedPages, ['1', '2']);
      expect(products.map((product) => product.id), [
        'ryzen-5-7600',
        'b650m-k',
        'ddr5-16g',
      ]);
    });

    test('throws a typed exception on non-2xx responses', () async {
      final client = _clientReturning({'detail': 'boom'}, statusCode: 503);

      await expectLater(
        client.fetchProducts(),
        throwsA(
          isA<StoreApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            503,
          ),
        ),
      );
    });
  });
}
