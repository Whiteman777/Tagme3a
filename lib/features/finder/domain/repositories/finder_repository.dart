import '../entities/finder_request.dart';
import '../entities/finder_result.dart';

abstract class FinderRepository {
  /// Returns backend-ranked results, falling back to the local demo catalogue
  /// when the API is unreachable.
  Future<FinderResult> find(FinderRequest request);
}
