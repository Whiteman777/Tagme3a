import 'package:equatable/equatable.dart';

import 'product.dart';

class HomeFeed extends Equatable {
  const HomeFeed({
    required this.deals,
    required this.laptops,
    required this.trending,
    required this.trackedOffers,
    required this.activeStores,
  });

  final List<Product> deals;
  final List<Product> laptops;
  final List<Product> trending;
  final int trackedOffers;
  final int activeStores;

  @override
  List<Object?> get props => [
    deals,
    laptops,
    trending,
    trackedOffers,
    activeStores,
  ];
}
