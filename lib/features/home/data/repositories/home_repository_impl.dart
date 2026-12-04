import '../../../../core/domain/entities/home_feed.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_data_source.dart';

class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._remote, {HomeDataSource? fallback})
    : _fallback = fallback;

  final HomeDataSource _remote;
  final HomeDataSource? _fallback;

  @override
  Future<HomeFeed> getHomeFeed() async {
    try {
      return await _remote.fetchFeed();
    } catch (_) {
      final fallback = _fallback;
      if (fallback == null) rethrow;
      // Offline demo, backend not started, timeout or malformed payload.
      return fallback.fetchFeed();
    }
  }
}
