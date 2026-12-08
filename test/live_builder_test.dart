import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tagme3a/core/data/store_api_client.dart';
import 'package:tagme3a/core/domain/entities/pc_build.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/features/builder/data/datasources/builder_data_source.dart';
import 'package:tagme3a/features/builder/data/repositories/builder_repository_impl.dart';

Map<String, dynamic> _row({
  required String slug,
  required String category,
  required int price,
  required int stores,
  String? imageUrl,
  Map<String, Object?> specs = const {},
}) => {
  'slug': slug,
  'category': category,
  'brand': 'Brand',
  'name': slug,
  'lowest_price_egp': '$price.00',
  'merchant_count': stores,
  'in_stock': true,
  if (imageUrl != null) 'image_url': imageUrl,
  'specs': specs,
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
              slug: 'ryzen-5-7600',
              category: 'cpu',
              price: 8300,
              stores: 4,
              imageUrl: 'https://images.example.test/ryzen-5.jpg',
              specs: {'socket': 'AM5', 'tdp': 65},
            ),
            _row(
              slug: 'ryzen-7-7800x3d',
              category: 'cpu',
              price: 18500,
              stores: 2,
              imageUrl: 'https://images.example.test/ryzen-7.jpg',
              specs: {'socket': 'AM5', 'tdp': 120},
            ),
            _row(
              slug: 'b650m-k',
              category: 'motherboard',
              price: 6200,
              stores: 3,
              specs: {'socket': 'AM5', 'memory': 'DDR5'},
            ),
            _row(
              slug: 'rtx-4070-super',
              category: 'gpu',
              price: 34000,
              stores: 4,
              specs: {
                'vram': '12GB',
                'tdp_reference_w': '220',
                'minimum_psu_w': '650',
              },
            ),
            _row(
              slug: 'ddr5-16g',
              category: 'ram',
              price: 2600,
              stores: 5,
              specs: {'type': 'DDR5', 'capacity_gb': 16},
            ),
            _row(
              slug: 'ddr5-8g',
              category: 'ram',
              price: 1400,
              stores: 2,
              specs: {'type': 'DDR5', 'capacity_gb': 8},
            ),
            _row(
              slug: 'psu-750',
              category: 'psu',
              price: 4200,
              stores: 3,
              specs: {'wattage': 750, 'efficiency': 'Gold'},
            ),
            _row(
              slug: '980-1tb',
              category: 'storage',
              price: 4100,
              stores: 6,
              specs: {'interface': 'NVMe', 'capacity_gb': 1000},
            ),
            _row(slug: 'legion-5', category: 'laptop', price: 60000, stores: 3),
          ],
          'total': 9,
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
  group('BuilderApiDataSource', () {
    test('maps catalog products into build slots and specs', () async {
      final dataSource = BuilderApiDataSource(_client());
      final options = await dataSource.fetchOptions();

      expect(options[ComponentSlot.cpu], hasLength(2));
      expect(options[ComponentSlot.cpu]!.map((part) => part.id), [
        'ryzen-5-7600',
        'ryzen-7-7800x3d',
      ]);
      expect(options[ComponentSlot.cpu]!.first.price, 8300);
      expect(
        options[ComponentSlot.cpu]!.first.imageUrl,
        'https://images.example.test/ryzen-5.jpg',
      );
      expect(options[ComponentSlot.cpu]!.first.specs, {
        'socket': 'AM5',
        'tdp': '65 W',
      });
      expect(
        options[ComponentSlot.cpu]!.last.imageUrl,
        'https://images.example.test/ryzen-7.jpg',
      );
      expect(options[ComponentSlot.cpu]!.first.powerDraw, 65);
      expect(options[ComponentSlot.cpu]!.first.recommended, isTrue);
      expect(options[ComponentSlot.cpu]!.last.powerDraw, 120);

      expect(options[ComponentSlot.gpu]!.single.powerDraw, 220);
      expect(options[ComponentSlot.gpu]!.single.minimumPsuW, 650);
      expect(options[ComponentSlot.psu]!.single.wattage, 750);
      expect(options[ComponentSlot.psu]!.single.powerDraw, 0);
      expect(options[ComponentSlot.ram], hasLength(2));
      final eightGbRam = options[ComponentSlot.ram]!.singleWhere(
        (part) => part.id == 'ddr5-8g',
      );
      expect(eightGbRam.specs['capacity_gb'], '8 GB');

      expect(options[ComponentSlot.pcCase], isEmpty);
      expect(options[ComponentSlot.cooler], isEmpty);
    });

    test('drops laptops and unpriced rows from the options', () async {
      final options = await BuilderApiDataSource(_client()).fetchOptions();

      final ids = options.values
          .expand((parts) => parts)
          .map((part) => part.id);
      expect(ids, isNot(contains('legion-5')));
      expect(ids, contains('980-1tb'));
    });

    test(
      'starts empty instead of combining incompatible recommendations',
      () async {
        final build = await BuilderApiDataSource(_client()).fetchInitialBuild();

        expect(build.parts, isEmpty);
        expect(build.warnings, isEmpty);
      },
    );
  });

  group('BuilderRepositoryImpl', () {
    test(
      'uses the bundled options when the API fails without preselecting parts',
      () async {
        final repository = BuilderRepositoryImpl(
          BuilderApiDataSource(_client(fail: true)),
          fallback: BuilderMockDataSource(),
        );

        final build = await repository.getInitialBuild();
        final options = await repository.getOptions();

        expect(build.parts, isEmpty);
        expect(options[ComponentSlot.gpu], isNotEmpty);
      },
    );

    test('returns live options untouched when the API answers', () async {
      final repository = BuilderRepositoryImpl(
        BuilderApiDataSource(_client()),
        fallback: BuilderMockDataSource(),
      );

      final options = await repository.getOptions();

      expect(options[ComponentSlot.cpu], hasLength(2));
      expect(options[ComponentSlot.cpu]!.first.id, 'ryzen-5-7600');
    });
  });

  test('componentSlotForCategory keeps laptops out of the builder', () {
    expect(componentSlotForCategory(ProductCategory.cpu), ComponentSlot.cpu);
    expect(
      componentSlotForCategory(ProductCategory.pcCase),
      ComponentSlot.pcCase,
    );
    expect(componentSlotForCategory(ProductCategory.laptop), isNull);
    expect(componentSlotForCategory(ProductCategory.prebuilt), isNull);
  });
}
