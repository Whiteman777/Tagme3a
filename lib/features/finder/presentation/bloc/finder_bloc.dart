import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/finder_request.dart';
import '../../domain/repositories/finder_repository.dart';
import 'finder_event.dart';
import 'finder_state.dart';

class FinderBloc extends Bloc<FinderEvent, FinderState> {
  FinderBloc({required FinderRepository repository})
    : _repository = repository,
      super(const FinderState()) {
    on<FinderBudgetChanged>(_onBudgetChanged);
    on<FinderDeviceChanged>(_onDeviceChanged);
    on<FinderUsageToggled>(_onUsageToggled);
    on<FinderPriorityChanged>(_onPriorityChanged);
    on<FinderRamChanged>(
      (event, emit) => _setPreference(emit, ram: event.value),
    );
    on<FinderStorageChanged>(
      (event, emit) => _setPreference(emit, storage: event.value),
    );
    on<FinderGpuChanged>(
      (event, emit) => _setPreference(emit, gpu: event.value),
    );
    on<FinderScreenChanged>(
      (event, emit) => _setPreference(emit, screen: event.value),
    );
    on<FinderMarketToggled>(_onMarketToggled);
    on<FinderBrandChanged>(
      (event, emit) => _setPreference(emit, brand: event.brand),
    );
    on<FinderSubmitted>(_onSubmitted);
    on<FinderReset>(_onReset);
  }

  final FinderRepository _repository;

  void _onBudgetChanged(FinderBudgetChanged event, Emitter<FinderState> emit) {
    final budget = event.budget.clamp(5000, 200000);
    emit(state.copyWith(request: state.request.copyWith(budget: budget)));
  }

  void _onDeviceChanged(FinderDeviceChanged event, Emitter<FinderState> emit) {
    var request = state.request.copyWith(device: event.device);
    final allowed = prioritiesFor(event.device);
    if (!allowed.contains(request.priority)) {
      request = request.copyWith(priority: FinderPriority.balanced);
    }
    emit(state.copyWith(request: request));
  }

  void _onUsageToggled(FinderUsageToggled event, Emitter<FinderState> emit) {
    final usages = [...state.request.usages];
    if (!usages.remove(event.usage)) usages.add(event.usage);
    emit(state.copyWith(request: state.request.copyWith(usages: usages)));
  }

  void _onPriorityChanged(
    FinderPriorityChanged event,
    Emitter<FinderState> emit,
  ) {
    emit(
      state.copyWith(request: state.request.copyWith(priority: event.priority)),
    );
  }

  void _onMarketToggled(FinderMarketToggled event, Emitter<FinderState> emit) {
    final preferences = [...state.request.marketPreferences];
    if (!preferences.remove(event.preference)) {
      preferences.add(event.preference);
    }
    emit(
      state.copyWith(
        request: state.request.copyWith(marketPreferences: preferences),
      ),
    );
  }

  void _setPreference(
    Emitter<FinderState> emit, {
    Object? ram = finderUnset,
    Object? storage = finderUnset,
    Object? gpu = finderUnset,
    Object? screen = finderUnset,
    Object? brand = finderUnset,
  }) {
    emit(
      state.copyWith(
        request: state.request.copyWith(
          ram: ram,
          storage: storage,
          gpu: gpu,
          screen: screen,
          brand: brand,
        ),
      ),
    );
  }

  Future<void> _onSubmitted(
    FinderSubmitted event,
    Emitter<FinderState> emit,
  ) async {
    final request = state.request;
    if (!request.isValid) {
      emit(
        state.copyWith(
          status: FinderStatus.failure,
          errorMessage: request.device == null
              ? 'اختار نوع الجهاز الأول.'
              : 'اختار استخدام واحد على الأقل.',
        ),
      );
      return;
    }

    emit(FinderState(request: request, status: FinderStatus.loading));
    try {
      final result = await _repository.find(request);
      emit(
        FinderState(
          request: request,
          status: FinderStatus.success,
          result: result,
        ),
      );
    } catch (_) {
      emit(
        FinderState(
          request: request,
          status: FinderStatus.failure,
          errorMessage: 'تعذر جلب الترشيحات. جرّب تاني.',
        ),
      );
    }
  }

  void _onReset(FinderReset event, Emitter<FinderState> emit) {
    emit(const FinderState());
  }
}

/// Priorities that make sense for each device. The requirements screen only
/// shows these, and switching devices resets an incompatible selection.
List<FinderPriority> prioritiesFor(FinderDevice device) {
  return switch (device) {
    FinderDevice.laptop => const [
      FinderPriority.maximumPerformance,
      FinderPriority.bestValue,
      FinderPriority.portability,
      FinderPriority.batteryLife,
      FinderPriority.balanced,
    ],
    FinderDevice.desktop => const [
      FinderPriority.maximumPerformance,
      FinderPriority.bestValue,
      FinderPriority.upgradeability,
      FinderPriority.quietOperation,
      FinderPriority.balanced,
    ],
  };
}
