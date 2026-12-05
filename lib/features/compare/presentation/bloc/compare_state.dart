import 'package:equatable/equatable.dart';

import '../../domain/entities/compare_item.dart';

class CompareState extends Equatable {
  const CompareState({this.items = const [], this.maxItems = 4});

  final List<CompareItem> items;
  final int maxItems;

  bool get isEmpty => items.isEmpty;
  bool get isFull => items.length >= maxItems;
  bool contains(String id) => items.any((item) => item.id == id);

  CompareState copyWith({List<CompareItem>? items}) {
    return CompareState(items: items ?? this.items, maxItems: maxItems);
  }

  @override
  List<Object?> get props => [items, maxItems];
}
