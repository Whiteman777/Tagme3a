import 'package:equatable/equatable.dart';

import '../../../../core/presentation/load_status.dart';
import '../../domain/entities/profile_summary.dart';

class ProfileState extends Equatable {
  const ProfileState({
    this.status = LoadStatus.initial,
    this.profile,
    this.errorMessage,
  });

  final LoadStatus status;
  final ProfileSummary? profile;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, profile, errorMessage];
}
