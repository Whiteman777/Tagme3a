import 'package:equatable/equatable.dart';

class ProfileSummary extends Equatable {
  const ProfileSummary({
    required this.displayName,
    required this.email,
    required this.membershipLabel,
    required this.savedBuildsCount,
    required this.favoriteCount,
  });

  final String displayName;
  final String email;
  final String membershipLabel;
  final int savedBuildsCount;
  final int favoriteCount;

  @override
  List<Object?> get props => [
    displayName,
    email,
    membershipLabel,
    savedBuildsCount,
    favoriteCount,
  ];
}
