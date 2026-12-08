import '../../../core/domain/entities/pc_build.dart';
import 'saved_build.dart';

Map<ComponentSlot, BuildPart> restoreSavedDesktopBuild(
  SavedRecommendation recommendation,
  Map<ComponentSlot, List<BuildPart>> availableOptions,
) {
  final optionsById = <String, BuildPart>{
    for (final parts in availableOptions.values)
      for (final part in parts) part.id: part,
  };
  final parts = <ComponentSlot, BuildPart>{};
  final productIds = recommendation.payload['product_ids'];
  if (productIds is List) {
    for (final id in productIds) {
      final part = optionsById[id.toString()];
      if (part != null) parts.putIfAbsent(part.slot, () => part);
    }
  }
  final savedComponents = recommendation.payload['components'];

  if (savedComponents is List) {
    for (final rawComponent in savedComponents) {
      if (rawComponent is! Map) continue;
      final component = Map<String, dynamic>.from(rawComponent);
      final id = component['product_id']?.toString();
      if (id == null || id.isEmpty) continue;
      final part =
          optionsById[id] ??
          _partFromSavedComponent(
            component,
            recommendation.payload['compatible'] == true,
          );
      if (part != null) parts.putIfAbsent(part.slot, () => part);
    }
  }

  return parts;
}

BuildPart? _partFromSavedComponent(
  Map<String, dynamic> component,
  bool compatible,
) {
  final slot = _slotFromSavedValue(
    component['slot']?.toString() ?? component['category']?.toString(),
  );
  final id = component['product_id']?.toString();
  final name = component['name']?.toString();
  final price = _toInt(component['price_egp']);
  if (slot == null ||
      id == null ||
      id.isEmpty ||
      name == null ||
      price == null) {
    return null;
  }

  final model = component['model']?.toString();
  final merchantKey = component['merchant_key']?.toString();
  final wattageMatch = slot == ComponentSlot.psu
      ? RegExp(
          r'\b(\d{3,4})\s?W\b',
          caseSensitive: false,
        ).firstMatch('$name ${model ?? ''}')
      : null;

  return BuildPart(
    id: id,
    slot: slot,
    name: name,
    brand: component['brand']?.toString() ?? '',
    specLine: model ?? '',
    price: price,
    stores: merchantKey == null ? 0 : 1,
    powerDraw: switch (slot) {
      ComponentSlot.cpu => 125,
      ComponentSlot.motherboard => 45,
      ComponentSlot.gpu => 250,
      ComponentSlot.ram => 10,
      ComponentSlot.psu || ComponentSlot.pcCase => 0,
      ComponentSlot.cooler => 10,
      ComponentSlot.storage => 8,
    },
    wattage: int.tryParse(wattageMatch?.group(1) ?? ''),
    compatible: compatible,
    recommended: true,
  );
}

ComponentSlot? _slotFromSavedValue(String? value) => switch (value) {
  'cpu' => ComponentSlot.cpu,
  'motherboard' => ComponentSlot.motherboard,
  'gpu' => ComponentSlot.gpu,
  'ram' => ComponentSlot.ram,
  'psu' => ComponentSlot.psu,
  'case' || 'pc_case' => ComponentSlot.pcCase,
  'cooler' => ComponentSlot.cooler,
  'storage' => ComponentSlot.storage,
  _ => null,
};

int? _toInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '');
}
