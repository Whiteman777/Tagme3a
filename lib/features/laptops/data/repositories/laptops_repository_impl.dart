import '../../../../core/domain/entities/laptop.dart';
import '../../domain/repositories/laptops_repository.dart';
import '../datasources/laptops_data_source.dart';

class LaptopsRepositoryImpl implements LaptopsRepository {
  const LaptopsRepositoryImpl(this._remote, {LaptopsDataSource? fallback})
    : _fallback = fallback;

  final LaptopsDataSource _remote;
  final LaptopsDataSource? _fallback;

  @override
  Future<List<Laptop>> getLaptops() async {
    try {
      return await _remote.fetchLaptops();
    } catch (_) {
      final fallback = _fallback;
      if (fallback == null) rethrow;
      return fallback.fetchLaptops();
    }
  }
}
