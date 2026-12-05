import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/compare_item.dart';
import 'compare_event.dart';
import 'compare_state.dart';

/// Keeps the up-to-four products selected for comparison.
class CompareBloc extends Bloc<CompareEvent, CompareState> {
  CompareBloc() : super(const CompareState()) {
    on<CompareItemToggled>(_onToggled);
    on<CompareItemRemoved>(_onRemoved);
    on<CompareCleared>(_onCleared);
  }

  void _onToggled(CompareItemToggled event, Emitter<CompareState> emit) {
    final selected = state.contains(event.item.id);
    if (selected) {
      emit(
        state.copyWith(
          items: List<CompareItem>.unmodifiable(
            state.items.where((item) => item.id != event.item.id),
          ),
        ),
      );
      return;
    }
    if (state.isFull) return;
    emit(
      state.copyWith(
        items: List<CompareItem>.unmodifiable([...state.items, event.item]),
      ),
    );
  }

  void _onRemoved(CompareItemRemoved event, Emitter<CompareState> emit) {
    emit(
      state.copyWith(
        items: List<CompareItem>.unmodifiable(
          state.items.where((item) => item.id != event.id),
        ),
      ),
    );
  }

  void _onCleared(CompareCleared event, Emitter<CompareState> emit) {
    emit(state.copyWith(items: const []));
  }
}
