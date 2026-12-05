import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tagme3a/core/data/store_api_client.dart';
import 'package:tagme3a/core/domain/entities/laptop.dart';
import 'package:tagme3a/features/laptops/data/datasources/laptops_data_source.dart';
import 'package:tagme3a/features/laptops/data/repositories/laptops_repository_impl.dart';

Map<String, dynamic> _row({
  required String slug,
  required String category,
  required int price,
  required int stores,
  Map<String, Object?> specs = const {},
  String? imageUrl,
}) => {
  'slug': slug,
  'category': category,
  'brand': 'Brand',
  'name': slug,
  'lowest_price_egp': '$price.00',
  'merchant_count': stores,
  'in_stock': true,
  'image_url': imageUrl,
  'specs': specs,
};

Map<String, Object?> _laptopSpecs({
  required String cpu,
  required String gpu,
  required int ramGb,
  required int storageGb,
  required String screen,
  required double weightKg,
}) => {
  'cpu': cpu,
  'gpu': gpu,
  'ram_gb': ramGb,
  'storage_gb': storageGb,
  'screen': screen,
  'weight_kg': weightKg,
};

StoreApiClient _client({bool fail = false}) {
  return StoreApiClient(
    baseUrl: 'http://test.local',
    client: MockClient((request) async {
      if (fail) {
        return http.Response('boom', 503);
      }
      return http.Response(
        jsonEncode({
          'items': [
            _row(
              slug: 'legion-5',
              category: 'laptop',
              price: 48900,
              stores: 4,
              imageUrl: 'https://cdn.example/legion.jpg',
              specs: _laptopSpecs(
                cpu: 'Ryzen 7 7840HS',
                gpu: 'RTX 4060',
                ramGb: 16,
                storageGb: 512,
                screen: '15.6 FHD 165Hz',
                weightKg: 2.4,
              ),
            ),
            _row(
              slug: 'zephyrus-g16',
              category: 'laptop',
              price: 89900,
              stores: 2,
              specs: _laptopSpecs(
                cpu: 'Core Ultra 9 185H',
                gpu: 'RTX 4070',
                ramGb: 32,
                storageGb: 1024,
                screen: '16 QHD 240Hz',
                weightKg: 1.85,
              ),
            ),
            _row(
              slug: 'ideapad-slim-3',
              category: 'laptop',
              price: 21900,
              stores: 5,
              specs: _laptopSpecs(
                cpu: 'Ryzen 5 7530U',
                gpu: 'Radeon Graphics',
                ramGb: 8,
                storageGb: 512,
                screen: '15.6 FHD 60Hz',
                weightKg: 1.62,
              ),
            ),
            _row(slug: 'ryzen-5-7600', category: 'cpu', price: 8300, stores: 4),
            _row(
              slug: 'unpriced-laptop',
              category: 'laptop',
              price: 0,
              stores: 0,
            ),
          ],
          'total': 5,
          'page': 1,
          'page_size': 100,
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
}

void main() {
  group('LaptopsApiDataSource', () {
    test('maps priced laptops and their catalog specs', () async {
      final laptops = await LaptopsApiDataSource(_client()).fetchLaptops();

      expect(laptops.map((laptop) => laptop.id), [
        'legion-5',
        'zephyrus-g16',
        'ideapad-slim-3',
      ]);

      final legion = laptops.first;
      expect(legion.processor, 'Ryzen 7 7840HS');
      expect(legion.gpu, 'RTX 4060');
      expect(legion.ram, '16 GB');
      expect(legion.storage, '512 GB');
      expect(legion.display, '15.6 FHD 165Hz');
      expect(legion.price, 48900);
      expect(legion.stores, 4);
      expect(legion.inStock, isTrue);
      expect(legion.rating, 0);
      expect(legion.imageUrl, 'https://cdn.example/legion.jpg');
    });

    test('derives use-case scores from the specs', () async {
      final laptops = await LaptopsApiDataSource(_client()).fetchLaptops();
      final byId = {for (final laptop in laptops) laptop.id: laptop};

      expect(
        byId['zephyrus-g16']!.useCaseScores[LaptopUseCase.gaming]!,
        greaterThan(byId['legion-5']!.useCaseScores[LaptopUseCase.gaming]!),
      );
      expect(
        byId['legion-5']!.useCaseScores[LaptopUseCase.gaming]!,
        greaterThan(
          byId['ideapad-slim-3']!.useCaseScores[LaptopUseCase.gaming]!,
        ),
      );
      expect(
        byId['ideapad-slim-3']!.useCaseScores[LaptopUseCase.student]!,
        greaterThan(
          byId['zephyrus-g16']!.useCaseScores[LaptopUseCase.student]!,
        ),
      );
      expect(byId['zephyrus-g16']!.useCases, contains(LaptopUseCase.threeD));
    });

    test('skips unpriced laptops and non-laptop categories', () async {
      final laptops = await LaptopsApiDataSource(_client()).fetchLaptops();
      final ids = laptops.map((laptop) => laptop.id);

      expect(ids, isNot(contains('unpriced-laptop')));
      expect(ids, isNot(contains('ryzen-5-7600')));
    });
  });

  group('LaptopsRepositoryImpl', () {
    test('falls back to bundled laptops when the API fails', () async {
      final repository = LaptopsRepositoryImpl(
        LaptopsApiDataSource(_client(fail: true)),
        fallback: LaptopsMockDataSource(),
      );

      final laptops = await repository.getLaptops();

      expect(laptops, hasLength(5));
      expect(laptops.first.id, 'laptop-legion-pro-5');
    });

    test('returns live laptops untouched when the API answers', () async {
      final repository = LaptopsRepositoryImpl(
        LaptopsApiDataSource(_client()),
        fallback: LaptopsMockDataSource(),
      );

      final laptops = await repository.getLaptops();

      expect(laptops, hasLength(3));
      expect(laptops.first.id, 'legion-5');
    });
  });
}
