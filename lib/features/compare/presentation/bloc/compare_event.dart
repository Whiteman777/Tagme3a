import 'package:equatable/equatable.dart';

import '../../domain/entities/compare_item.dart';

abstract class CompareEvent extends Equatable {
  const CompareEvent();

  @override
  List<Object?> get props => [];
}

/// Adds the item to the comparison, or removes it when already selected.
class CompareItemToggled extends CompareEvent {
  const CompareItemToggled(this.item);

  final CompareItem item;

  @override
  List<Object?> get props => [item];
}

class CompareItemRemoved extends CompareEvent {
  const CompareItemRemoved(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

class CompareCleared extends CompareEvent {
  const CompareCleared();
}
