import '../entities/profile_summary.dart';

abstract interface class ProfileRepository {
  Future<ProfileSummary> getProfileSummary();
}
