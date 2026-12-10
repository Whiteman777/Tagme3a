import '../../../core/domain/entities/pc_build.dart';
import 'saved_build.dart';

Map<ComponentSlot, BuildPart> restoreSavedDesktopBuild(
  SavedRecommendation recommendation,
  Map<ComponentSlot, List<BuildPart>> availableOptions,
) {
  final optionsById = <String, BuildPart>{};
  for (final part in availableOptions.values.expand((parts) => parts)) {
    optionsById[part.id] = part;
    if (part.backendId case final backendId?) {
      optionsById[backendId.toString()] = part;
    }
  }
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
  final specs = _specs(component['specs']);
  final wattageMatch = slot == ComponentSlot.psu
      ? RegExp(
          r'\b(\d{3,4})\s?W\b',
          caseSensitive: false,
        ).firstMatch('$name ${model ?? ''}')
      : null;

  return BuildPart(
    id: id,
    backendId: int.tryParse(id),
    slot: slot,
    name: name,
    brand: component['brand']?.toString() ?? '',
    specLine: model ?? '',
    imageAsset: _nonEmpty(component['image_asset'] ?? component['imageAsset']),
    imageUrl: _nonEmpty(component['image_url'] ?? component['imageUrl']),
    specs: specs,
    price: price,
    stores: merchantKey == null ? 0 : 1,
    powerDraw: estimatedPartPowerDraw(slot, specs),
    wattage:
        _specInt(specs, const ['wattage', 'power_w', 'watts', 'watt']) ??
        int.tryParse(wattageMatch?.group(1) ?? ''),
    minimumPsuW: slot == ComponentSlot.gpu
        ? _specInt(specs, const ['minimum_psu_w'])
        : null,
    compatible: compatible,
    recommended: true,
  );
}

String? _nonEmpty(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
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

Map<String, String> _specs(Object? value) {
  if (value is! Map) return const {};
  return Map.unmodifiable({
    for (final entry in value.entries)
      if (entry.value != null) entry.key.toString(): entry.value.toString(),
  });
}

int? _specInt(Map<String, String> specs, List<String> keys) {
  for (final key in keys) {
    for (final entry in specs.entries) {
      if (entry.key.toLowerCase() != key) continue;
      final match = RegExp(r'\d+').firstMatch(entry.value);
      if (match != null) return int.tryParse(match.group(0)!);
    }
  }
  return null;
}
