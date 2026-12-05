import '../../../../core/constants/app_assets.dart';
import '../../../../core/data/store_api_client.dart';
import '../../../../core/domain/entities/laptop.dart';
import '../../../../core/domain/entities/product.dart';
import '../../../../core/domain/entities/product_category.dart';

abstract class LaptopsDataSource {
  Future<List<Laptop>> fetchLaptops();
}

/// Reads laptops from the live catalog and derives the per-use-case profile
/// the scorer needs from each product's structured specs.
class LaptopsApiDataSource implements LaptopsDataSource {
  LaptopsApiDataSource(this._client);

  final StoreApiClient _client;

  @override
  Future<List<Laptop>> fetchLaptops() async {
    final products = await _client.fetchProducts();
    final laptops = [
      for (final product in products)
        if (product.category == ProductCategory.laptop && product.price > 0)
          _laptopFrom(product),
    ];
    if (laptops.isEmpty) {
      throw const FormatException('The catalog has no priced laptops.');
    }
    return List<Laptop>.unmodifiable(laptops);
  }

  Laptop _laptopFrom(Product product) {
    final specs = product.specs;
    final processor = specs['cpu'] ?? specs['processor'] ?? '—';
    final gpu = specs['gpu'] ?? specs['graphics'] ?? '—';
    final ram = specs['ram_gb'] ?? specs['ram'] ?? specs['memory'] ?? '—';
    final storage = specs['storage_gb'] ?? specs['storage'] ?? '—';
    final display = specs['screen'] ?? specs['display'] ?? '—';
    final ramGb = _firstInt(ram) ?? 0;
    final weightKg = _firstDouble(specs['weight_kg']);
    final scores = deriveUseCaseScores(
      cpu: processor,
      gpu: gpu,
      ramGb: ramGb,
      screen: display,
      weightKg: weightKg,
    );

    return Laptop(
      id: product.id,
      name: product.name,
      brand: product.brand,
      imageAsset: AppAssets.laptop,
      imageUrl: product.imageUrl,
      price: product.price,
      oldPrice: product.oldPrice,
      processor: processor,
      gpu: gpu,
      ram: ram,
      storage: storage,
      display: display,
      rating: product.rating,
      stores: product.stores,
      inStock: product.inStock,
      useCases: _useCasesFrom(scores),
      useCaseScores: scores,
    );
  }
}

/// Bundled fallback used offline, in tests and when the catalog is
/// unreachable.
class LaptopsMockDataSource implements LaptopsDataSource {
  @override
  Future<List<Laptop>> fetchLaptops() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _laptops;
  }

  static const List<Laptop> _laptops = [
    Laptop(
      id: 'laptop-legion-pro-5',
      name: 'Lenovo Legion Pro 5 16IRX9',
      brand: 'Lenovo',
      imageAsset: AppAssets.laptop,
      price: 65000,
      oldPrice: 69999,
      processor: 'i7-14700HX',
      gpu: 'RTX 4070 8GB',
      ram: '32GB DDR5',
      storage: '1TB NVMe',
      display: '16" 2.5K 240Hz',
      rating: 4.8,
      stores: 4,
      inStock: true,
      useCases: [
        LaptopUseCase.gaming,
        LaptopUseCase.engineering,
        LaptopUseCase.editing,
        LaptopUseCase.threeD,
      ],
      useCaseScores: {
        LaptopUseCase.gaming: 98,
        LaptopUseCase.engineering: 94,
        LaptopUseCase.editing: 93,
        LaptopUseCase.threeD: 95,
        LaptopUseCase.student: 78,
      },
    ),
    Laptop(
      id: 'laptop-hp-victus-15',
      name: 'HP Victus 15',
      brand: 'HP',
      imageAsset: AppAssets.laptop,
      price: 39999,
      oldPrice: 43999,
      processor: 'i5-13420H',
      gpu: 'RTX 4060 8GB',
      ram: '16GB DDR5',
      storage: '512GB NVMe',
      display: '15.6" FHD 144Hz',
      rating: 4.5,
      stores: 5,
      inStock: true,
      useCases: [LaptopUseCase.gaming, LaptopUseCase.student],
      useCaseScores: {
        LaptopUseCase.gaming: 90,
        LaptopUseCase.engineering: 82,
        LaptopUseCase.editing: 84,
        LaptopUseCase.threeD: 76,
        LaptopUseCase.student: 94,
      },
    ),
    Laptop(
      id: 'laptop-rog-zephyrus-g14',
      name: 'ASUS ROG Zephyrus G14',
      brand: 'ASUS',
      imageAsset: AppAssets.laptop,
      price: 82500,
      processor: 'Ryzen 9 8945HS',
      gpu: 'RTX 4070 8GB',
      ram: '32GB DDR5',
      storage: '1TB NVMe',
      display: '14" OLED 120Hz',
      rating: 4.9,
      stores: 3,
      inStock: true,
      useCases: [
        LaptopUseCase.gaming,
        LaptopUseCase.engineering,
        LaptopUseCase.editing,
        LaptopUseCase.threeD,
      ],
      useCaseScores: {
        LaptopUseCase.gaming: 94,
        LaptopUseCase.engineering: 89,
        LaptopUseCase.editing: 96,
        LaptopUseCase.threeD: 92,
        LaptopUseCase.student: 72,
      },
    ),
    Laptop(
      id: 'laptop-msi-thin-15',
      name: 'MSI Thin 15 B13V',
      brand: 'MSI',
      imageAsset: AppAssets.laptop,
      price: 45900,
      oldPrice: 48900,
      processor: 'i5-12450H',
      gpu: 'RTX 4050 6GB',
      ram: '16GB DDR4',
      storage: '512GB NVMe',
      display: '15.6" FHD 144Hz',
      rating: 4.4,
      stores: 4,
      inStock: true,
      useCases: [LaptopUseCase.gaming, LaptopUseCase.student],
      useCaseScores: {
        LaptopUseCase.gaming: 86,
        LaptopUseCase.engineering: 78,
        LaptopUseCase.editing: 80,
        LaptopUseCase.threeD: 74,
        LaptopUseCase.student: 90,
      },
    ),
    Laptop(
      id: 'laptop-dell-xps-15',
      name: 'Dell XPS 15',
      brand: 'Dell',
      imageAsset: AppAssets.laptop,
      price: 74000,
      processor: 'i7-13700H',
      gpu: 'RTX 4050 6GB',
      ram: '16GB DDR5',
      storage: '512GB NVMe',
      display: '15.6" OLED 60Hz',
      rating: 4.7,
      stores: 2,
      inStock: false,
      useCases: [
        LaptopUseCase.engineering,
        LaptopUseCase.editing,
        LaptopUseCase.student,
      ],
      useCaseScores: {
        LaptopUseCase.gaming: 74,
        LaptopUseCase.engineering: 94,
        LaptopUseCase.editing: 92,
        LaptopUseCase.threeD: 86,
        LaptopUseCase.student: 88,
      },
    ),
  ];
}

/// Deterministic per-use-case scores derived from catalog specs.
///
/// The backend carries CPU/GPU/RAM/screen/weight fields but no editorial
/// scores, so the app profiles each laptop from those values. The 0-99 range
/// matches the scorer's expectations and the bundled demo data.
Map<LaptopUseCase, int> deriveUseCaseScores({
  required String cpu,
  required String gpu,
  required int ramGb,
  String screen = '',
  double? weightKg,
}) {
  final gpuTier = _gpuTier(gpu);
  final cpuTier = _cpuTier(cpu);
  final ramTier = _ramTier(ramGb);
  final refresh = _refreshTier(screen);
  final highRes = _isHighResolution(screen);
  final portable = weightKg != null && weightKg <= 1.8;

  int clamp(int value) => value.clamp(40, 99).toInt();

  final gaming = clamp(
    45 + gpuTier * 9 + (cpuTier - 3) * 3 + (refresh >= 3 ? 5 : 0) + ramTier,
  );
  final engineering = clamp(
    55 + cpuTier * 5 + ramTier * 3 + gpuTier * 2 + (portable ? 4 : 0),
  );
  final editing = clamp(
    48 +
        gpuTier * 6 +
        cpuTier * 3 +
        ramTier * 3 +
        (highRes ? 5 : 0) +
        (refresh >= 3 ? 3 : 0),
  );
  final threeD = clamp(45 + gpuTier * 8 + cpuTier * 3 + ramTier * 4);
  final student = clamp(
    70 +
        (portable ? 8 : 0) +
        (ramTier >= 3 ? 4 : 0) +
        (gpuTier <= 1 ? 6 : 0) -
        (gpuTier >= 4 ? 8 : 0),
  );

  return Map.unmodifiable({
    LaptopUseCase.gaming: gaming,
    LaptopUseCase.engineering: engineering,
    LaptopUseCase.editing: editing,
    LaptopUseCase.threeD: threeD,
    LaptopUseCase.student: student,
  });
}

List<LaptopUseCase> _useCasesFrom(Map<LaptopUseCase, int> scores) {
  final ranked = scores.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final strong = [
    for (final entry in ranked)
      if (entry.value >= 78) entry.key,
  ];
  return List<LaptopUseCase>.unmodifiable(
    strong.isEmpty ? [ranked.first.key] : strong.take(4),
  );
}

int _gpuTier(String gpu) {
  final upper = gpu.toUpperCase();
  final rtx = RegExp(r'(?:RTX|GTX)\s*(\d{4})').firstMatch(upper);
  if (rtx != null) {
    final model = int.parse(rtx.group(1)!);
    final tier = model % 100;
    final base = switch (tier) {
      >= 80 => 5,
      >= 70 => 4,
      >= 60 => 3,
      >= 50 => 2,
      _ => 1,
    };
    return model < 2000 ? (base - 1).clamp(0, 5).toInt() : base;
  }
  if (upper.contains('ARC')) return 1;
  if (upper.contains('RADEON GRAPHICS') ||
      upper.contains('IRIS') ||
      upper.contains('UHD') ||
      upper.contains('INTEL GRAPHICS')) {
    return 0;
  }
  return 0;
}

int _cpuTier(String cpu) {
  final upper = cpu.toUpperCase();
  if (upper.contains('I9') ||
      upper.contains('RYZEN 9') ||
      upper.contains('ULTRA 9')) {
    return 5;
  }
  if (upper.contains('I7') ||
      upper.contains('RYZEN 7') ||
      upper.contains('ULTRA 7')) {
    return 4;
  }
  if (upper.contains('I5') ||
      upper.contains('RYZEN 5') ||
      upper.contains('ULTRA 5')) {
    return 3;
  }
  if (upper.contains('I3') || upper.contains('RYZEN 3')) return 2;
  return 3;
}

int _ramTier(int ramGb) {
  if (ramGb >= 32) return 4;
  if (ramGb >= 16) return 3;
  if (ramGb >= 8) return 2;
  return 1;
}

int _refreshTier(String screen) {
  final match = RegExp(
    r'(\d{2,3})\s*HZ',
    caseSensitive: false,
  ).firstMatch(screen);
  final hz = match == null ? 60 : int.parse(match.group(1)!);
  if (hz >= 165) return 4;
  if (hz >= 120) return 3;
  if (hz >= 90) return 2;
  return 1;
}

bool _isHighResolution(String screen) {
  final upper = screen.toUpperCase();
  return upper.contains('OLED') ||
      upper.contains('QHD') ||
      upper.contains('2.5K') ||
      upper.contains('2K') ||
      upper.contains('4K');
}

int? _firstInt(String raw) {
  final match = RegExp(r'\d+').firstMatch(raw);
  return match == null ? null : int.parse(match.group(0)!);
}

double? _firstDouble(String? raw) {
  if (raw == null) return null;
  final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(raw);
  return match == null ? null : double.parse(match.group(1)!);
}
