import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/data/mock_catalog_data.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/features/catalog/data/datasources/catalog_data_source.dart';
import 'package:tagme3a/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:tagme3a/features/product/data/datasources/product_data_source.dart';
import 'package:tagme3a/features/product/data/repositories/product_repository_impl.dart';

class _FailingCatalogDataSource implements CatalogDataSource {
  @override
  Future<List<Product>> fetchProducts() async {
    throw StateError('offline');
  }
}

class _FailingProductDataSource implements ProductDataSource {
  @override
  Future<Product> fetchProduct(String id) async {
    throw StateError('offline');
  }
}

void main() {
  group('live catalog repository', () {
    test('falls back to the bundled catalogue when the API fails', () async {
      final repository = CatalogRepositoryImpl(
        _FailingCatalogDataSource(),
        fallback: CatalogMockDataSource(),
      );

      final products = await repository.getProducts();

      expect(products, hasLength(MockCatalogData.products.length));
      expect(products.first.id, MockCatalogData.products.first.id);
    });

    test('returns backend results untouched when the API answers', () async {
      final repository = CatalogRepositoryImpl(
        CatalogMockDataSource(),
        fallback: _FailingCatalogDataSource(),
      );

      final products = await repository.getProducts();

      expect(products.first.id, MockCatalogData.products.first.id);
    });
  });

  group('live product repository', () {
    test('falls back to the bundled product when the API fails', () async {
      final known = MockCatalogData.products.first;
      final repository = ProductRepositoryImpl(
        _FailingProductDataSource(),
        fallback: ProductMockDataSource(),
      );

      final product = await repository.getProductById(known.id);

      expect(product.id, known.id);
      expect(product.name, known.name);
    });

    test('rethrows when no fallback can resolve the product', () async {
      final repository = ProductRepositoryImpl(
        _FailingProductDataSource(),
        fallback: ProductMockDataSource(),
      );

      await expectLater(
        repository.getProductById('backend-only-slug'),
        throwsA(isA<StateError>()),
      );
    });
  });
}
