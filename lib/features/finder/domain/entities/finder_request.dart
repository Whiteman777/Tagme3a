import 'package:equatable/equatable.dart';

/// The kind of machine the guided finder should recommend.
enum FinderDevice { laptop, desktop }

extension FinderDeviceX on FinderDevice {
  String get label => switch (this) {
    FinderDevice.laptop => 'لابتوب',
    FinderDevice.desktop => 'كمبيوتر مكتبي',
  };

  String get description => switch (this) {
    FinderDevice.laptop => 'خفيف وسهل التنقل',
    FinderDevice.desktop => 'أداء أعلى وإمكانية ترقية',
  };
}

/// What the device will be used for. Multiple values are allowed.
enum FinderUsage {
  gaming,
  programming,
  design,
  videoEditing,
  threeD,
  office,
  daily,
  ai,
}

extension FinderUsageX on FinderUsage {
  String get label => switch (this) {
    FinderUsage.gaming => 'الألعاب',
    FinderUsage.programming => 'البرمجة',
    FinderUsage.design => 'التصميم الجرافيكي',
    FinderUsage.videoEditing => 'المونتاج',
    FinderUsage.threeD => 'التصميم ثلاثي الأبعاد',
    FinderUsage.office => 'الدراسة والمكتب',
    FinderUsage.daily => 'الاستخدام اليومي',
    FinderUsage.ai => 'الذكاء الاصطناعي',
  };

  FinderUseCase get useCase => switch (this) {
    FinderUsage.gaming => FinderUseCase.gaming,
    FinderUsage.programming => FinderUseCase.engineering,
    FinderUsage.design => FinderUseCase.editing,
    FinderUsage.videoEditing => FinderUseCase.editing,
    FinderUsage.threeD => FinderUseCase.threeD,
    FinderUsage.office => FinderUseCase.student,
    FinderUsage.daily => FinderUseCase.student,
    FinderUsage.ai => FinderUseCase.engineering,
  };
}

/// Use cases accepted by the backend recommender.
enum FinderUseCase {
  gaming('gaming'),
  engineering('engineering'),
  editing('editing'),
  threeD('3d'),
  student('student');

  const FinderUseCase(this.wireValue);

  final String wireValue;
}

/// The single optimisation goal that tunes the ranking.
enum FinderPriority {
  maximumPerformance,
  bestValue,
  upgradeability,
  portability,
  batteryLife,
  quietOperation,
  balanced,
}

extension FinderPriorityX on FinderPriority {
  String get label => switch (this) {
    FinderPriority.maximumPerformance => 'أقصى أداء',
    FinderPriority.bestValue => 'أفضل قيمة مقابل السعر',
    FinderPriority.upgradeability => 'قابلية الترقية',
    FinderPriority.portability => 'سهولة التنقل',
    FinderPriority.batteryLife => 'عمر البطارية',
    FinderPriority.quietOperation => 'تشغيل هادئ',
    FinderPriority.balanced => 'أداء متوازن',
  };
}

/// Optional Egyptian-market signals selected by the user.
enum FinderMarketPreference { bestValue, pickupOrShipping, localWarranty }

extension FinderMarketPreferenceX on FinderMarketPreference {
  String get label => switch (this) {
    FinderMarketPreference.bestValue => 'أفضل قيمة مقابل السعر',
    FinderMarketPreference.pickupOrShipping => 'متاح للاستلام أو الشحن',
    FinderMarketPreference.localWarranty => 'ضمان محلي رسمي',
  };

  String get description => switch (this) {
    FinderMarketPreference.bestValue => 'نفضّل السعر الإجمالي والقيمة.',
    FinderMarketPreference.pickupOrShipping => 'خيارات يسهل استلامها.',
    FinderMarketPreference.localWarranty => 'منتجات بضمان محلي معتمد.',
  };
}

/// Sentinel used by [FinderRequest.copyWith] to distinguish `null` from
/// "leave unchanged".
const Object finderUnset = Object();

/// Immutable draft of the guided finder wizard.
class FinderRequest extends Equatable {
  const FinderRequest({
    this.budget = 80000,
    this.device,
    this.usages = const [],
    this.priority = FinderPriority.balanced,
    this.ram,
    this.storage,
    this.gpu,
    this.screen,
    this.marketPreferences = const [],
    this.brand,
  });

  final int budget;
  final FinderDevice? device;
  final List<FinderUsage> usages;
  final FinderPriority priority;
  final String? ram;
  final String? storage;
  final String? gpu;
  final String? screen;
  final List<FinderMarketPreference> marketPreferences;
  final String? brand;

  bool get isValid => device != null && usages.isNotEmpty;

  bool get wantsLocalStock =>
      marketPreferences.contains(FinderMarketPreference.localWarranty);

  bool get prioritisesValue =>
      priority == FinderPriority.bestValue ||
      priority == FinderPriority.balanced ||
      marketPreferences.contains(FinderMarketPreference.bestValue);

  /// The backend accepts one use case, so pick the most demanding one selected.
  FinderUseCase get primaryUseCase {
    for (final usage in const [
      FinderUsage.threeD,
      FinderUsage.videoEditing,
      FinderUsage.design,
      FinderUsage.gaming,
      FinderUsage.programming,
      FinderUsage.ai,
      FinderUsage.office,
      FinderUsage.daily,
    ]) {
      if (usages.contains(usage)) return usage.useCase;
    }
    return FinderUseCase.student;
  }

  int? get ramGb => _leadingInt(ram);

  int? get storageGb => _sizeInGb(storage);

  FinderRequest copyWith({
    int? budget,
    Object? device = finderUnset,
    List<FinderUsage>? usages,
    FinderPriority? priority,
    Object? ram = finderUnset,
    Object? storage = finderUnset,
    Object? gpu = finderUnset,
    Object? screen = finderUnset,
    List<FinderMarketPreference>? marketPreferences,
    Object? brand = finderUnset,
  }) {
    return FinderRequest(
      budget: budget ?? this.budget,
      device: identical(device, finderUnset)
          ? this.device
          : device as FinderDevice?,
      usages: usages ?? this.usages,
      priority: priority ?? this.priority,
      ram: identical(ram, finderUnset) ? this.ram : ram as String?,
      storage: identical(storage, finderUnset)
          ? this.storage
          : storage as String?,
      gpu: identical(gpu, finderUnset) ? this.gpu : gpu as String?,
      screen: identical(screen, finderUnset) ? this.screen : screen as String?,
      marketPreferences: marketPreferences ?? this.marketPreferences,
      brand: identical(brand, finderUnset) ? this.brand : brand as String?,
    );
  }

  @override
  List<Object?> get props => [
    budget,
    device,
    usages,
    priority,
    ram,
    storage,
    gpu,
    screen,
    marketPreferences,
    brand,
  ];
}

int? _leadingInt(String? value) {
  if (value == null) return null;
  final match = RegExp(r'\d+').firstMatch(value);
  if (match == null) return null;
  return int.tryParse(match.group(0)!);
}

/// Reads "16 GB", "1 TB" or "512GB" into gigabytes.
int? _sizeInGb(String? value) {
  if (value == null) return null;
  final tb = RegExp(r'(\d+)\s*TB', caseSensitive: false).firstMatch(value);
  if (tb != null) return int.tryParse(tb.group(1)!)! * 1024;
  final gb = RegExp(r'(\d+)\s*GB', caseSensitive: false).firstMatch(value);
  if (gb != null) return int.tryParse(gb.group(1)!);
  return null;
}
