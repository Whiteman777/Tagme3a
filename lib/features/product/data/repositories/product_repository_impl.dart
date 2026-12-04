import '../../../../core/domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_data_source.dart';

class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl(this._remote, {ProductDataSource? fallback})
    : _fallback = fallback;

  final ProductDataSource _remote;
  final ProductDataSource? _fallback;

  @override
  Future<Product> getProductById(String id) async {
    try {
      return await _remote.fetchProduct(id);
    } catch (_) {
      final fallback = _fallback;
      if (fallback == null) rethrow;
      // The screen keeps showing the list preview if both sources miss.
      return fallback.fetchProduct(id);
    }
  }
}
