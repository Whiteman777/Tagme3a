import '../../domain/entities/profile_summary.dart';
import '../../domain/repositories/profile_repository.dart';
import '../models/profile_summary_model.dart';

class ProfileMockDataSource {
  Future<ProfileSummaryModel> fetchProfileSummary() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return ProfileSummaryModel.demo();
  }
}

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._dataSource);

  final ProfileMockDataSource _dataSource;

  @override
  Future<ProfileSummary> getProfileSummary() =>
      _dataSource.fetchProfileSummary();
}
