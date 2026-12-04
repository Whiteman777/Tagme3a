import '../../../../core/domain/entities/product.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../datasources/catalog_data_source.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl(this._remote, {CatalogDataSource? fallback})
    : _fallback = fallback;

  final CatalogDataSource _remote;
  final CatalogDataSource? _fallback;

  @override
  Future<List<Product>> getProducts() async {
    try {
      // An empty list is a valid backend answer and is returned as-is.
      return await _remote.fetchProducts();
    } catch (_) {
      final fallback = _fallback;
      if (fallback == null) rethrow;
      // Offline demo, backend not started, timeout or malformed payload.
      return fallback.fetchProducts();
    }
  }
}
