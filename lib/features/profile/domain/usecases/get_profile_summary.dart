import '../entities/profile_summary.dart';
import '../repositories/profile_repository.dart';

class GetProfileSummary {
  const GetProfileSummary(this._repository);

  final ProfileRepository _repository;

  Future<ProfileSummary> call() => _repository.getProfileSummary();
}
