import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/load_status.dart';
import '../../domain/usecases/get_profile_summary.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc({required this.getProfileSummary}) : super(const ProfileState()) {
    on<ProfileStarted>(_load);
    on<ProfileReloadRequested>(_load);
  }

  final GetProfileSummary getProfileSummary;

  Future<void> _load(ProfileEvent event, Emitter<ProfileState> emit) async {
    emit(ProfileState(status: LoadStatus.loading, profile: state.profile));
    try {
      final profile = await getProfileSummary();
      emit(ProfileState(status: LoadStatus.success, profile: profile));
    } catch (_) {
      emit(
        const ProfileState(
          status: LoadStatus.failure,
          errorMessage: 'تعذر تحميل بيانات الحساب.',
        ),
      );
    }
  }
}
