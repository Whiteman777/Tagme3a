import 'package:equatable/equatable.dart';

import '../../../../core/domain/entities/price_alert.dart';
import '../../../../core/presentation/load_status.dart';

class AlertsState extends Equatable {
  const AlertsState({
    this.status = LoadStatus.initial,
    this.alerts = const [],
    this.errorMessage,
    this.actionMessage,
  });

  final LoadStatus status;
  final List<PriceAlert> alerts;
  final String? errorMessage;
  final String? actionMessage;

  int get enabledCount => alerts.where((alert) => alert.enabled).length;

  AlertsState copyWith({
    LoadStatus? status,
    List<PriceAlert>? alerts,
    String? errorMessage,
    String? actionMessage,
  }) {
    return AlertsState(
      status: status ?? this.status,
      alerts: alerts ?? this.alerts,
      errorMessage: errorMessage,
      actionMessage: actionMessage,
    );
  }

  @override
  List<Object?> get props => [status, alerts, errorMessage, actionMessage];
}
