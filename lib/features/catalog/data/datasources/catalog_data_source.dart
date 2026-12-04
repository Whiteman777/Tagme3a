import '../../../../core/data/mock_catalog_data.dart';
import '../../../../core/data/store_api_client.dart';
import '../../../../core/domain/entities/product.dart';

abstract class CatalogDataSource {
  Future<List<Product>> fetchProducts();
}

/// Bundled demo catalogue used offline and as a fallback when the backend is
/// unreachable.
class CatalogMockDataSource implements CatalogDataSource {
  @override
  Future<List<Product>> fetchProducts() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return List<Product>.unmodifiable(MockCatalogData.products);
  }
}

/// Live catalogue backed by `GET /api/v1/products`.
class CatalogApiDataSource implements CatalogDataSource {
  const CatalogApiDataSource(this._client);

  final StoreApiClient _client;

  @override
  Future<List<Product>> fetchProducts() => _client.fetchProducts();
}
