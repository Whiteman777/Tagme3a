import '../../domain/entities/profile_summary.dart';

class ProfileSummaryModel extends ProfileSummary {
  const ProfileSummaryModel({
    required super.displayName,
    required super.email,
    required super.membershipLabel,
    required super.savedBuildsCount,
    required super.favoriteCount,
  });

  factory ProfileSummaryModel.demo() => const ProfileSummaryModel(
    displayName: 'مصطفى محمود',
    email: 'mostafa@tagme3a.demo',
    membershipLabel: 'حساب تجريبي',
    savedBuildsCount: 2,
    favoriteCount: 7,
  );
}
