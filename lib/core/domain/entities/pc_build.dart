import 'package:equatable/equatable.dart';

import 'product_category.dart';

enum ComponentSlot { cpu, motherboard, gpu, ram, psu, pcCase, cooler, storage }

/// Maps a product category onto the builder slot it fills. Laptops are not
/// buildable and return `null`.
ComponentSlot? componentSlotForCategory(ProductCategory category) =>
    switch (category) {
      ProductCategory.cpu => ComponentSlot.cpu,
      ProductCategory.gpu => ComponentSlot.gpu,
      ProductCategory.motherboard => ComponentSlot.motherboard,
      ProductCategory.ram => ComponentSlot.ram,
      ProductCategory.psu => ComponentSlot.psu,
      ProductCategory.pcCase => ComponentSlot.pcCase,
      ProductCategory.cooler => ComponentSlot.cooler,
      ProductCategory.storage => ComponentSlot.storage,
      ProductCategory.laptop => null,
      ProductCategory.prebuilt => null,
    };

extension ComponentSlotX on ComponentSlot {
  String get label => switch (this) {
    ComponentSlot.cpu => 'المعالج',
    ComponentSlot.motherboard => 'اللوحة الأم',
    ComponentSlot.gpu => 'كارت الشاشة',
    ComponentSlot.ram => 'الرامات',
    ComponentSlot.psu => 'مزود الطاقة',
    ComponentSlot.pcCase => 'الصندوق',
    ComponentSlot.cooler => 'التبريد',
    ComponentSlot.storage => 'التخزين',
  };

  String get shortLabel => switch (this) {
    ComponentSlot.cpu => 'CPU',
    ComponentSlot.motherboard => 'Motherboard',
    ComponentSlot.gpu => 'GPU',
    ComponentSlot.ram => 'RAM',
    ComponentSlot.psu => 'PSU',
    ComponentSlot.pcCase => 'Case',
    ComponentSlot.cooler => 'Cooler',
    ComponentSlot.storage => 'Storage',
  };
}

int estimatedPartPowerDraw(ComponentSlot slot, Map<String, String> specs) {
  if (slot == ComponentSlot.psu) return 0;
  final keys = switch (slot) {
    ComponentSlot.cpu => const [
      'tdp',
      'power_draw_w',
      'wattage',
      'power_draw',
      'power',
    ],
    ComponentSlot.gpu => const [
      'tdp',
      'power_draw_w',
      'wattage',
      'power_draw',
      'power',
      'tdp_reference_w',
    ],
    _ => const [
      'tdp',
      'power_draw_w',
      'wattage',
      'power_draw',
      'power',
      'tdp_reference_w',
    ],
  };
  for (final key in keys) {
    for (final entry in specs.entries) {
      if (entry.key.toLowerCase() != key) continue;
      final match = RegExp(r'\d+').firstMatch(entry.value);
      if (match != null) return int.parse(match.group(0)!);
    }
  }
  return switch (slot) {
    ComponentSlot.cpu => 125,
    ComponentSlot.motherboard => 45,
    ComponentSlot.gpu => 250,
    ComponentSlot.ram => 10,
    ComponentSlot.psu => 0,
    ComponentSlot.pcCase => 0,
    ComponentSlot.cooler => 10,
    ComponentSlot.storage => 8,
  };
}

class BuildPart extends Equatable {
  const BuildPart({
    required this.id,
    required this.slot,
    required this.name,
    required this.brand,
    required this.specLine,
    required this.price,
    required this.stores,
    required this.powerDraw,
    this.backendId,
    this.imageAsset,
    this.imageUrl,
    this.specs = const {},
    this.compatible = true,
    this.wattage,
    this.minimumPsuW,
    this.recommended = false,
    this.note,
  });

  final String id;
  final int? backendId;
  final ComponentSlot slot;
  final String name;
  final String brand;
  final String specLine;
  final String? imageAsset;
  final String? imageUrl;
  final Map<String, String> specs;
  final int price;
  final int stores;
  final int powerDraw;
  final int? wattage;
  final int? minimumPsuW;
  final bool compatible;
  final bool recommended;
  final String? note;

  BuildPart copyWith({bool? recommended}) => BuildPart(
    id: id,
    backendId: backendId,
    slot: slot,
    name: name,
    brand: brand,
    specLine: specLine,
    imageAsset: imageAsset,
    imageUrl: imageUrl,
    specs: specs,
    price: price,
    stores: stores,
    powerDraw: powerDraw,
    wattage: wattage,
    minimumPsuW: minimumPsuW,
    compatible: compatible,
    recommended: recommended ?? this.recommended,
    note: note,
  );

  @override
  List<Object?> get props => [
    id,
    backendId,
    slot,
    name,
    brand,
    specLine,
    imageAsset,
    imageUrl,
    specs,
    price,
    stores,
    powerDraw,
    wattage,
    minimumPsuW,
    compatible,
    recommended,
    note,
  ];
}

enum BuildIssueSeverity { info, warning, error }

class BuildWarning extends Equatable {
  const BuildWarning({
    required this.id,
    required this.severity,
    required this.title,
    required this.message,
    this.actionLabel,
    this.fixPartId,
  });

  final String id;
  final BuildIssueSeverity severity;
  final String title;
  final String message;
  final String? actionLabel;
  final String? fixPartId;

  @override
  List<Object?> get props => [
    id,
    severity,
    title,
    message,
    actionLabel,
    fixPartId,
  ];
}

class PcBuild extends Equatable {
  const PcBuild({
    required this.parts,
    required this.warnings,
    required this.compatibility,
    required this.estimatedWatts,
    required this.psuWatts,
    this.isBalanced = false,
  });

  final Map<ComponentSlot, BuildPart> parts;
  final List<BuildWarning> warnings;
  final int compatibility;
  final int estimatedWatts;
  final int psuWatts;
  final bool isBalanced;

  int get total => parts.values.fold(0, (sum, part) => sum + part.price);

  int get completedSlots => parts.length;

  int get totalSlots => ComponentSlot.values.length;

  bool get isComplete => parts.length == ComponentSlot.values.length;

  PcBuild copyWith({
    Map<ComponentSlot, BuildPart>? parts,
    List<BuildWarning>? warnings,
    int? compatibility,
    int? estimatedWatts,
    int? psuWatts,
    bool? isBalanced,
  }) {
    return PcBuild(
      parts: parts ?? this.parts,
      warnings: warnings ?? this.warnings,
      compatibility: compatibility ?? this.compatibility,
      estimatedWatts: estimatedWatts ?? this.estimatedWatts,
      psuWatts: psuWatts ?? this.psuWatts,
      isBalanced: isBalanced ?? this.isBalanced,
    );
  }

  @override
  List<Object?> get props => [
    parts,
    warnings,
    compatibility,
    estimatedWatts,
    psuWatts,
    isBalanced,
  ];
}
