import '../../../../core/domain/entities/pc_build.dart';
import '../../domain/repositories/builder_repository.dart';
import '../datasources/builder_data_source.dart';

class BuilderRepositoryImpl implements BuilderRepository {
  const BuilderRepositoryImpl(this._remote, {BuilderDataSource? fallback})
    : _fallback = fallback;

  final BuilderDataSource _remote;
  final BuilderDataSource? _fallback;

  @override
  Future<PcBuild> getInitialBuild() async {
    try {
      return await _remote.fetchInitialBuild();
    } catch (_) {
      final fallback = _fallback;
      if (fallback == null) rethrow;
      return fallback.fetchInitialBuild();
    }
  }

  @override
  Future<Map<ComponentSlot, List<BuildPart>>> getOptions() async {
    try {
      return await _remote.fetchOptions();
    } catch (_) {
      final fallback = _fallback;
      if (fallback == null) rethrow;
      return fallback.fetchOptions();
    }
  }
}
