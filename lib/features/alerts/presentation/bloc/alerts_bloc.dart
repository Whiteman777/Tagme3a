import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/entities/price_alert.dart';
import '../../../../core/notifications/fcm_token_service.dart';
import '../../../../core/presentation/load_status.dart';
import '../../domain/repositories/alerts_repository.dart';
import '../../domain/usecases/get_price_alerts.dart';
import 'alerts_event.dart';
import 'alerts_state.dart';

class AlertsBloc extends Bloc<AlertsEvent, AlertsState> {
  AlertsBloc({
    required GetPriceAlerts getPriceAlerts,
    required AlertsRepository repository,
  }) : _getPriceAlerts = getPriceAlerts,
       _repository = repository,
       super(const AlertsState()) {
    on<AlertsStarted>(_onStarted);
    on<AlertToggled>(_onToggled);
    on<AlertDeleted>(_onDeleted);
    on<AlertsAllToggled>(_onAllToggled);
    on<AlertAddedForProduct>(_onAdded);
  }

  final GetPriceAlerts _getPriceAlerts;
  final AlertsRepository _repository;

  Future<void> _onStarted(
    AlertsStarted event,
    Emitter<AlertsState> emit,
  ) async {
    emit(state.copyWith(status: LoadStatus.loading, errorMessage: null));
    try {
      final alerts = await _getPriceAlerts();
      emit(AlertsState(status: LoadStatus.success, alerts: alerts));
    } catch (_) {
      emit(
        state.copyWith(
          status: LoadStatus.failure,
          errorMessage: 'alertsLoadError',
        ),
      );
    }
  }

  Future<void> _onToggled(AlertToggled event, Emitter<AlertsState> emit) async {
    try {
      await _repository.setActive(event.id, event.enabled);
    } catch (_) {
      emit(
        state.copyWith(
          status: LoadStatus.success,
          errorMessage: 'alertsUpdateFailed',
        ),
      );
      return;
    }
    final next = [
      for (final alert in state.alerts)
        if (alert.id == event.id)
          alert.copyWith(enabled: event.enabled)
        else
          alert,
    ];
    emit(
      state.copyWith(
        alerts: next,
        status: LoadStatus.success,
        errorMessage: null,
        actionMessage: 'alertsUpdated',
      ),
    );
  }

  Future<void> _onDeleted(AlertDeleted event, Emitter<AlertsState> emit) async {
    try {
      await _repository.deleteAlert(event.id);
    } catch (_) {
      emit(
        state.copyWith(
          status: LoadStatus.success,
          errorMessage: 'alertsDeleteFailed',
        ),
      );
      return;
    }
    final next = state.alerts.where((alert) => alert.id != event.id).toList();
    emit(
      state.copyWith(
        alerts: next,
        status: LoadStatus.success,
        errorMessage: null,
        actionMessage: 'alertsDeleted',
      ),
    );
  }

  Future<void> _onAllToggled(
    AlertsAllToggled event,
    Emitter<AlertsState> emit,
  ) async {
    try {
      await Future.wait(
        state.alerts.map(
          (alert) => _repository.setActive(alert.id, event.enabled),
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: LoadStatus.success,
          errorMessage: 'alertsAllUpdateFailed',
        ),
      );
      add(const AlertsStarted());
      return;
    }
    final next = [
      for (final alert in state.alerts) alert.copyWith(enabled: event.enabled),
    ];
    emit(
      state.copyWith(
        alerts: next,
        status: LoadStatus.success,
        errorMessage: null,
        actionMessage: 'alertsAllUpdated',
      ),
    );
  }

  Future<void> _onAdded(
    AlertAddedForProduct event,
    Emitter<AlertsState> emit,
  ) async {
    final product = event.product;
    if (state.alerts.any((alert) => alert.productId == product.id)) return;
    String? pushNotice;
    final tokenStatus = await FcmTokenService().getToken();
    if (tokenStatus.error != null) {
      pushNotice = 'alertSavedNotificationUnavailable';
    } else if (!tokenStatus.authorized) {
      pushNotice = 'alertSavedNotificationPermission';
    } else if (tokenStatus.token == null) {
      pushNotice = 'alertSavedNotificationToken';
    } else {
      try {
        await _repository.registerDeviceToken(
          tokenStatus.token!,
          fcmPlatformLabel(),
        );
      } catch (_) {
        pushNotice = 'alertSavedNotificationRegistration';
      }
    }
    late final PriceAlert alert;
    try {
      alert = await _repository.createAlert(product);
    } catch (_) {
      emit(
        state.copyWith(
          status: LoadStatus.success,
          errorMessage: 'alertCreateFailed',
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        alerts: [alert, ...state.alerts],
        status: LoadStatus.success,
        errorMessage: null,
        actionMessage: pushNotice ?? 'alertSaved',
      ),
    );
  }
}
