import '../../../../core/data/mock_catalog_data.dart';
import '../../../../core/data/store_api_client.dart';
import '../../../../core/domain/entities/product.dart';

abstract class ProductDataSource {
  Future<Product> fetchProduct(String id);
}

/// Bundled demo product used when the backend is unreachable.
class ProductMockDataSource implements ProductDataSource {
  @override
  Future<Product> fetchProduct(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 240));
    final product = MockCatalogData.byId(id);
    if (product == null) {
      throw StateError('Product not found: $id');
    }
    return product;
  }
}

/// Live product detail backed by `GET /api/v1/products/{slug}`.
class ProductApiDataSource implements ProductDataSource {
  const ProductApiDataSource(this._client);

  final StoreApiClient _client;

  @override
  Future<Product> fetchProduct(String id) => _client.fetchProduct(id);
}
