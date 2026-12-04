import 'package:equatable/equatable.dart';

import '../../domain/entities/finder_request.dart';

abstract class FinderEvent extends Equatable {
  const FinderEvent();

  @override
  List<Object?> get props => [];
}

class FinderBudgetChanged extends FinderEvent {
  const FinderBudgetChanged(this.budget);

  final int budget;

  @override
  List<Object?> get props => [budget];
}

class FinderDeviceChanged extends FinderEvent {
  const FinderDeviceChanged(this.device);

  final FinderDevice device;

  @override
  List<Object?> get props => [device];
}

class FinderUsageToggled extends FinderEvent {
  const FinderUsageToggled(this.usage);

  final FinderUsage usage;

  @override
  List<Object?> get props => [usage];
}

class FinderPriorityChanged extends FinderEvent {
  const FinderPriorityChanged(this.priority);

  final FinderPriority priority;

  @override
  List<Object?> get props => [priority];
}

class FinderRamChanged extends FinderEvent {
  const FinderRamChanged(this.value);

  final String? value;

  @override
  List<Object?> get props => [value];
}

class FinderStorageChanged extends FinderEvent {
  const FinderStorageChanged(this.value);

  final String? value;

  @override
  List<Object?> get props => [value];
}

class FinderGpuChanged extends FinderEvent {
  const FinderGpuChanged(this.value);

  final String? value;

  @override
  List<Object?> get props => [value];
}

class FinderScreenChanged extends FinderEvent {
  const FinderScreenChanged(this.value);

  final String? value;

  @override
  List<Object?> get props => [value];
}

class FinderMarketToggled extends FinderEvent {
  const FinderMarketToggled(this.preference);

  final FinderMarketPreference preference;

  @override
  List<Object?> get props => [preference];
}

class FinderBrandChanged extends FinderEvent {
  const FinderBrandChanged(this.brand);

  final String? brand;

  @override
  List<Object?> get props => [brand];
}

class FinderSubmitted extends FinderEvent {
  const FinderSubmitted();
}

class FinderReset extends FinderEvent {
  const FinderReset();
}
