import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tagme3a/core/data/store_api_client.dart';
import 'package:tagme3a/core/domain/entities/home_feed.dart';
import 'package:tagme3a/features/home/data/datasources/home_data_source.dart';
import 'package:tagme3a/features/home/data/repositories/home_repository_impl.dart';

Map<String, dynamic> _row({
  required String slug,
  required String category,
  required int price,
  required int spread,
  required int stores,
}) => {
  'slug': slug,
  'category': category,
  'brand': 'Brand',
  'name': slug,
  'lowest_price_egp': '$price.00',
  'highest_price_egp': '${price + spread}.00',
  'price_spread_egp': '$spread.00',
  'merchant_count': stores,
};

StoreApiClient _liveClient() {
  return StoreApiClient(
    baseUrl: 'http://test.local',
    client: MockClient((request) async {
      final headers = {'content-type': 'application/json; charset=utf-8'};
      if (request.url.path.endsWith('/merchants')) {
        return http.Response(
          jsonEncode([
            for (var index = 0; index < 4; index++)
              {'id': index, 'key': 'm$index', 'name': 'Merchant $index'},
          ]),
          200,
          headers: headers,
        );
      }
      return http.Response(
        jsonEncode({
          'items': [
            _row(
              slug: 'laptop-legion',
              category: 'laptop',
              price: 50000,
              spread: 1000,
              stores: 3,
            ),
            _row(
              slug: 'gpu-4070',
              category: 'gpu',
              price: 30000,
              spread: 2500,
              stores: 4,
            ),
            _row(
              slug: 'cpu-7600',
              category: 'cpu',
              price: 9000,
              spread: 0,
              stores: 2,
            ),
            _row(
              slug: 'gpu-4060',
              category: 'gpu',
              price: 18000,
              spread: 800,
              stores: 3,
            ),
            _row(
              slug: 'ram-16',
              category: 'ram',
              price: 2600,
              spread: 300,
              stores: 4,
            ),
          ],
          'total': 5,
          'page': 1,
          'page_size': 100,
        }),
        200,
        headers: headers,
      );
    }),
  );
}

class _FailingHomeDataSource implements HomeDataSource {
  @override
  Future<HomeFeed> fetchFeed() async {
    throw StateError('offline');
  }
}

void main() {
  group('HomeApiDataSource', () {
    test('derives deals, trending, laptops and trust stats', () async {
      final feed = await HomeApiDataSource(_liveClient()).fetchFeed();

      expect(feed.laptops.map((product) => product.id), ['laptop-legion']);
      expect(feed.deals.first.id, 'gpu-4070');
      expect(feed.deals.take(3).map((product) => product.id), [
        'gpu-4070',
        'gpu-4060',
        'ram-16',
      ]);
      expect(feed.deals, hasLength(4));
      expect(feed.trending, hasLength(4));
      expect(
        feed.trending.any((product) => product.category.isLaptop),
        isFalse,
      );
      expect(feed.trending.first.id, 'ram-16');
      expect(feed.trackedOffers, 16);
      expect(feed.verifiedStores, 4);
      expect(feed.updatedAt, 'الآن');
    });
  });

  group('HomeRepositoryImpl', () {
    test('falls back to the bundled feed when the API fails', () async {
      final repository = HomeRepositoryImpl(
        _FailingHomeDataSource(),
        fallback: HomeMockDataSource(),
      );

      final feed = await repository.getHomeFeed();

      expect(feed.deals, isNotEmpty);
      expect(feed.laptops, isNotEmpty);
      expect(feed.trending, isNotEmpty);
      expect(feed.verifiedStores, 6);
    });
  });
}
