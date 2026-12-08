import 'package:equatable/equatable.dart';

import 'finder_request.dart';

/// One part of a recommended desktop build.
class FinderComponent extends Equatable {
  const FinderComponent({
    required this.slot,
    required this.name,
    required this.brand,
    this.productId,
    this.model,
    this.priceEgp,
    this.merchantKey,
    this.offerUrl,
    this.imageUrl,
    this.specs = const {},
  });

  /// Backend category key (cpu, gpu, motherboard, ram, psu, case, cooler,
  /// storage).
  final String slot;
  final String name;
  final String brand;
  final int? productId;
  final String? model;
  final int? priceEgp;
  final String? merchantKey;
  final String? offerUrl;
  final String? imageUrl;
  final Map<String, String> specs;

  String get slotLabel => switch (slot) {
    'cpu' => 'المعالج',
    'motherboard' => 'اللوحة الأم',
    'gpu' => 'كارت الشاشة',
    'ram' => 'الرامات',
    'psu' => 'مزود الطاقة',
    'case' || 'pc_case' => 'الصندوق',
    'cooler' => 'التبريد',
    'storage' => 'التخزين',
    _ => slot,
  };

  @override
  List<Object?> get props => [
    slot,
    name,
    brand,
    productId,
    model,
    priceEgp,
    merchantKey,
    offerUrl,
    imageUrl,
    specs,
  ];
}

/// A complete desktop build returned by the optimiser.
class FinderBuild extends Equatable {
  const FinderBuild({
    required this.components,
    required this.totalEgp,
    required this.compatible,
    required this.complete,
    this.estimatedLoadW,
    this.recommendedPsuW,
    this.score,
    this.issues = const [],
    this.overBudgetBy = 0,
    this.caseAlternatives = const [],
    this.gpuAlternatives = const [],
  });

  final List<FinderComponent> components;
  final int totalEgp;
  final bool compatible;
  final bool complete;
  final int? estimatedLoadW;
  final int? recommendedPsuW;
  final double? score;
  final List<String> issues;
  final int overBudgetBy;
  final List<FinderComponent> caseAlternatives;
  final List<FinderBuild> gpuAlternatives;

  bool get isOverBudget => overBudgetBy > 0;

  int get compatibilityPercent => compatible ? 100 : 72;

  FinderBuild copyWith({
    List<FinderComponent>? components,
    int? totalEgp,
    int? overBudgetBy,
    List<FinderComponent>? caseAlternatives,
    List<FinderBuild>? gpuAlternatives,
  }) {
    return FinderBuild(
      components: components ?? this.components,
      totalEgp: totalEgp ?? this.totalEgp,
      compatible: compatible,
      complete: complete,
      estimatedLoadW: estimatedLoadW,
      recommendedPsuW: recommendedPsuW,
      score: score,
      issues: issues,
      overBudgetBy: overBudgetBy ?? this.overBudgetBy,
      caseAlternatives: caseAlternatives ?? this.caseAlternatives,
      gpuAlternatives: gpuAlternatives ?? this.gpuAlternatives,
    );
  }

  @override
  List<Object?> get props => [
    components,
    totalEgp,
    compatible,
    complete,
    estimatedLoadW,
    recommendedPsuW,
    score,
    issues,
    overBudgetBy,
    caseAlternatives,
    gpuAlternatives,
  ];
}

/// A laptop recommendation returned by the backend.
class FinderLaptop extends Equatable {
  const FinderLaptop({
    required this.id,
    required this.name,
    required this.brand,
    required this.priceEgp,
    required this.score,
    this.merchantKey,
    this.offerUrl,
    this.specCoverage,
    this.specs = const [],
    this.reasons = const [],
    this.warnings = const [],
  });

  final String id;
  final String name;
  final String brand;
  final int priceEgp;
  final double score;
  final String? merchantKey;
  final String? offerUrl;
  final double? specCoverage;
  final List<String> specs;
  final List<String> reasons;
  final List<String> warnings;

  int get matchPercent => score.round().clamp(0, 100);

  @override
  List<Object?> get props => [
    id,
    name,
    brand,
    priceEgp,
    score,
    merchantKey,
    offerUrl,
    specCoverage,
    specs,
    reasons,
    warnings,
  ];
}

/// Everything the results screen needs for one request.
class FinderResult extends Equatable {
  const FinderResult({
    required this.request,
    this.builds = const [],
    this.laptops = const [],
    this.fromBackend = false,
    this.notice,
    this.lowerBudgetEgp,
    this.upperBudgetEgp,
    this.minimumBudgetEgp,
  });

  final FinderRequest request;
  final List<FinderBuild> builds;
  final List<FinderLaptop> laptops;
  final bool fromBackend;
  final String? notice;
  final int? lowerBudgetEgp;
  final int? upperBudgetEgp;
  final int? minimumBudgetEgp;

  bool get isEmpty => builds.isEmpty && laptops.isEmpty;

  FinderResult copyWith({String? notice}) {
    return FinderResult(
      request: request,
      builds: builds,
      laptops: laptops,
      fromBackend: fromBackend,
      notice: notice ?? this.notice,
      lowerBudgetEgp: lowerBudgetEgp,
      upperBudgetEgp: upperBudgetEgp,
      minimumBudgetEgp: minimumBudgetEgp,
    );
  }

  @override
  List<Object?> get props => [
    request,
    builds,
    laptops,
    fromBackend,
    notice,
    lowerBudgetEgp,
    upperBudgetEgp,
    minimumBudgetEgp,
  ];
}
