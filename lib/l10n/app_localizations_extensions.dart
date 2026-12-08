import '../core/domain/entities/laptop.dart';
import '../core/domain/entities/product_category.dart';
import '../core/utils/currency.dart' as currency;
import '../features/finder/domain/entities/finder_request.dart';
import 'app_localizations.dart';

extension AppLocalizationsUi on AppLocalizations {
  String formatEgp(num value) => '${currency.formatNumber(value)} $currencyEgp';

  String categoryName(ProductCategory category) => switch (category) {
    ProductCategory.cpu => categoryCpu,
    ProductCategory.gpu => categoryGpu,
    ProductCategory.motherboard => categoryMotherboard,
    ProductCategory.ram => categoryRam,
    ProductCategory.storage => categoryStorage,
    ProductCategory.psu => categoryPsu,
    ProductCategory.cooler => categoryCooler,
    ProductCategory.pcCase => categoryCase,
    ProductCategory.laptop => categoryLaptop,
    ProductCategory.prebuilt => categoryPrebuilt,
  };

  String finderDeviceName(FinderDevice device) => switch (device) {
    FinderDevice.laptop => finderLaptop,
    FinderDevice.desktop => finderDesktop,
  };

  String finderDeviceDetails(FinderDevice device) => switch (device) {
    FinderDevice.laptop => finderLaptopDescription,
    FinderDevice.desktop => finderDesktopDescription,
  };

  String finderComponentName(String slot) =>
      _categoryNameFromId(slot == 'pc_case' ? 'case' : slot);

  String finderUsageName(FinderUsage usage) => switch (usage) {
    FinderUsage.gaming => usageGaming,
    FinderUsage.programming => usageProgramming,
    FinderUsage.design => usageDesign,
    FinderUsage.videoEditing => usageVideoEditing,
    FinderUsage.threeD => usage3d,
    FinderUsage.office => usageOffice,
    FinderUsage.daily => usageDaily,
    FinderUsage.ai => usageAi,
  };

  String finderPriorityName(FinderPriority priority) => switch (priority) {
    FinderPriority.maximumPerformance => priorityPerformance,
    FinderPriority.bestValue => priorityValue,
    FinderPriority.upgradeability => priorityUpgradeability,
    FinderPriority.portability => priorityPortability,
    FinderPriority.batteryLife => priorityBattery,
    FinderPriority.quietOperation => priorityQuiet,
    FinderPriority.balanced => priorityBalanced,
  };

  String laptopUseName(LaptopUseCase useCase) => switch (useCase) {
    LaptopUseCase.gaming => laptopUseGaming,
    LaptopUseCase.engineering => laptopUseEngineering,
    LaptopUseCase.editing => laptopUseEditing,
    LaptopUseCase.threeD => laptopUse3d,
    LaptopUseCase.student => laptopUseStudent,
  };

  String finderBudgetRange(int index) => switch (index) {
    0 => budgetRange5to15,
    1 => budgetRange15to30,
    2 => budgetRange30to50,
    3 => budgetRange50to75,
    4 => budgetRange75to100,
    5 => budgetRange100to150,
    _ => budgetOver150,
  };

  String budgetTierName(int budget) {
    if (budget <= 15000) return budgetEconomic;
    if (budget <= 30000) return budgetMedium;
    if (budget <= 50000) return budgetMidHigh;
    if (budget <= 75000) return budgetHigh;
    return budgetPremium;
  }

  String localizedAlertsMessage(String message) => switch (message) {
    'alertsUpdated' => alertsUpdated,
    'alertsDeleted' => alertsDeleted,
    'alertsAllUpdated' => alertsAllUpdated,
    'alertSaved' => alertSaved,
    'alertSavedNotificationUnavailable' => alertSavedNotificationUnavailable,
    'alertSavedNotificationPermission' => alertSavedNotificationPermission,
    'alertSavedNotificationToken' => alertSavedNotificationToken,
    'alertSavedNotificationRegistration' => alertSavedNotificationRegistration,
    'alertsUpdateFailed' => alertsUpdateFailed,
    'alertsDeleteFailed' => alertsDeleteFailed,
    'alertsAllUpdateFailed' => alertsAllUpdateFailed,
    'alertCreateFailed' => alertCreateFailed,
    'alertsLoadError' => alertsLoadError,
    _ => message,
  };

  String localizedLaptopReason(String reason) {
    final parts = reason.split('|');
    final value = parts.length > 1 ? parts[1] : '';
    switch (parts.first) {
      case 'gamingPerformance':
        return laptopReasonGamingPerformance(value);
      case 'highRefresh':
        return laptopReasonHighRefresh;
      case 'engineeringCpu':
        return laptopReasonEngineeringCpu(value);
      case 'largeProjects':
        return laptopReasonLargeProjects(value);
      case 'editingGpu':
        return laptopReasonEditingGpu(value);
      case 'accurateDisplay':
        return laptopReasonAccurateDisplay(value);
      case 'renderingMemory':
        return laptopReasonRenderingMemory(value);
      case '3dGpu':
        return laptopReason3dGpu(value);
      case 'studentValue':
        return laptopReasonStudentValue;
      case 'lightweight':
        return laptopReasonLightweight;
      case 'localStock':
        return laptopReasonLocalStock;
      case 'underBudget':
        return laptopReasonUnderBudget;
    }

    final gpu = RegExp(
      r'^(.+) graphics carries the heaviest weight for (.+) workloads\.$',
    ).firstMatch(reason);
    if (gpu != null) {
      return finderApiGpuReason(gpu.group(1)!, _localizedUsage(gpu.group(2)!));
    }
    final cpu = RegExp(
      r'^(.+) gives this laptop the processing headroom (.+) work needs\.$',
    ).firstMatch(reason);
    if (cpu != null) {
      return finderApiCpuReason(cpu.group(1)!, _localizedUsage(cpu.group(2)!));
    }
    final ram = RegExp(r'^(.+) of memory covers (.+) multitasking\.$')
        .firstMatch(reason);
    if (ram != null) {
      return finderApiRamReason(ram.group(1)!, _localizedUsage(ram.group(2)!));
    }
    final storage = RegExp(
      r'^(.+) of storage leaves room for large files and projects\.$',
    ).firstMatch(reason);
    if (storage != null) return finderApiStorageReason(storage.group(1)!);
    final display = RegExp(r'^(.+) display suits (.+) workloads\.$')
        .firstMatch(reason);
    if (display != null) {
      return finderApiDisplayReason(
        display.group(1)!,
        _localizedUsage(display.group(2)!),
      );
    }
    final portability = RegExp(r'^(.+) keeps the laptop easy to carry\.$')
        .firstMatch(reason);
    if (portability != null) {
      return finderApiPortabilityReason(portability.group(1)!);
    }
    final battery = RegExp(
      r'^(.+) battery supports longer unplugged sessions\.$',
    ).firstMatch(reason);
    if (battery != null) return finderApiBatteryReason(battery.group(1)!);

    final budget = RegExp(
      r'^Fits the EGP ([\d,]+) budget with EGP ([\d,]+) to spare\.$',
    ).firstMatch(reason);
    if (budget != null) {
      return finderApiFitsBudgetReason(budget.group(1)!, budget.group(2)!);
    }
    final overBudget = RegExp(
      r'^(?:No eligible laptop fit the requested budget; this close alternative exceeds it|A close alternative exceeds your requested budget) by EGP ([\d,]+)\.$',
    ).firstMatch(reason);
    if (overBudget != null) {
      return finderApiOverBudgetReason(overBudget.group(1)!);
    }
    final median = RegExp(
      r'^Priced ([\d.]+)% below the median matching laptop in this result set\.$',
    ).firstMatch(reason);
    if (median != null) return finderApiMedianReason(median.group(1)!);

    final oldGaming = RegExp(r'^أداء ألعاب قوي مع (.+)$').firstMatch(reason);
    if (oldGaming != null)
      return laptopReasonGamingPerformance(oldGaming.group(1)!);
    final oldCpu = RegExp(r'^معالج (.+) للبرامج الهندسية$').firstMatch(reason);
    if (oldCpu != null) return laptopReasonEngineeringCpu(oldCpu.group(1)!);
    final oldRam = RegExp(r'^(.+) لفتح المشاريع الكبيرة$').firstMatch(reason);
    if (oldRam != null) return laptopReasonLargeProjects(oldRam.group(1)!);
    final oldEditing = RegExp(r'^مناسب للمونتاج مع (.+)$').firstMatch(reason);
    if (oldEditing != null) return laptopReasonEditingGpu(oldEditing.group(1)!);
    final oldDisplay = RegExp(r'^شاشة (.+) بألوان دقيقة$').firstMatch(reason);
    if (oldDisplay != null) {
      return laptopReasonAccurateDisplay(oldDisplay.group(1)!);
    }
    final oldMemory = RegExp(r'^ذاكرة (.+) لرندر المشاهد$').firstMatch(reason);
    if (oldMemory != null) {
      return laptopReasonRenderingMemory(oldMemory.group(1)!);
    }
    final oldGpu = RegExp(r'^(.+) لتسريع التصميم ثلاثي الأبعاد$')
        .firstMatch(reason);
    if (oldGpu != null) return laptopReason3dGpu(oldGpu.group(1)!);
    if (reason == 'شاشة عالية التحديث مناسبة للألعاب') {
      return laptopReasonHighRefresh;
    }
    if (reason == 'سعر مناسب للدراسة والاستخدام اليومي') {
      return laptopReasonStudentValue;
    }
    if (reason == 'خفيف ومتوازن في الأداء') return laptopReasonLightweight;
    if (reason == 'متوفر محلياً بدون انتظار الاستيراد') {
      return laptopReasonLocalStock;
    }
    if (reason == 'أقل من ميزانيتك وبهوامش توفير') {
      return laptopReasonUnderBudget;
    }
    if (reason == 'أداء قوي مقابل السعر') return laptopReasonStrongValue;
    return reason;
  }

  String localizedFinderWarning(String warning) {
    final parts = warning.split('|');
    if (parts.first == 'unavailable') return finderUnavailableWarning;
    if (parts.first == 'overBudget' && parts.length > 1) {
      return finderOverBudgetWarning(parts[1]);
    }
    final oldBudget = RegExp(r'^أعلى من ميزانيتك بـ ([\d,]+) ج\.م$')
        .firstMatch(warning);
    if (oldBudget != null) return finderOverBudgetWarning(oldBudget.group(1)!);
    if (warning == 'غير متوفر محلياً حالياً') return finderUnavailableWarning;
    final missing = RegExp(
      r"^(.+) is missing from the curated specs; that signal is not scored\.$",
    ).firstMatch(warning);
    if (missing != null) {
      return finderApiMissingSpecWarning(_localizedApiSpec(missing.group(1)!));
    }
    final unknown = RegExp(
      r"^(.+) value '(.+)' is not in the curated scoring table; that signal is not scored\.$",
    ).firstMatch(warning);
    if (unknown != null) {
      return finderApiUnknownSpecWarning(
        _localizedApiSpec(unknown.group(1)!),
        unknown.group(2)!,
      );
    }
    final coverage = RegExp(
      r'^Spec coverage is (\d+)%; enrich this SKU for a more confident score\.$',
    ).firstMatch(warning);
    if (coverage != null) {
      return finderApiSpecCoverageWarning(coverage.group(1)!);
    }
    return warning;
  }

  String localizedBuildIssue(String issue) {
    final parts = issue.split('|');
    final code = parts.first;
    final component = parts.length > 1 ? finderComponentName(parts[1]) : '';
    return switch (code) {
      'psu-headroom' || 'psu-missing' => finderPsuIssue,
      'DUPLICATE_CATEGORY' => finderIssueDuplicateCategory,
      'UNSUPPORTED_CATEGORY' => finderIssueUnsupportedCategory,
      'MISSING_COMPONENT' => finderIssueMissingComponent(component),
      'CPU_SOCKET_MISMATCH' => finderIssueCpuSocketMismatch,
      'CPU_SOCKET_UNKNOWN' => finderIssueCpuSocketUnknown,
      'RAM_CAPACITY_FALLBACK' => finderIssueRamCapacityFallback,
      'RAM_TYPE_MISMATCH' => finderIssueRamTypeMismatch,
      'CPU_MEMORY_MISMATCH' => finderIssueCpuMemoryMismatch,
      'RAM_TYPE_UNKNOWN' => finderIssueRamTypeUnknown,
      'MOTHERBOARD_FORM_FACTOR_UNKNOWN' =>
        finderIssueMotherboardFormFactorUnknown,
      'CASE_FORM_FACTOR_MISMATCH' => finderIssueCaseFormFactorMismatch,
      'CASE_FORM_FACTOR_UNKNOWN' => finderIssueCaseFormFactorUnknown,
      'GPU_TOO_LONG' => finderIssueGpuTooLong,
      'COOLER_SOCKET_MISMATCH' => finderIssueCoolerSocketMismatch,
      'COOLER_SOCKET_UNKNOWN' => finderIssueCoolerSocketUnknown,
      'COOLER_TOO_TALL' => finderIssueCoolerTooTall,
      'COOLER_UNDERSIZED' => finderIssueCoolerUndersized,
      'POWER_ESTIMATE_INCOMPLETE' => finderIssuePowerEstimateIncomplete,
      'GPU_POWER_REFERENCE' => finderIssueGpuPowerReference,
      'PSU_WATTAGE_UNKNOWN' => finderIssuePsuWattageUnknown,
      'PSU_UNDERSIZED' => finderIssuePsuUndersized,
      'PSU_CONNECTOR_MISMATCH' => finderIssuePsuConnectors,
      'STORAGE_NO_M2' => finderIssueStorageNoM2,
      'STORAGE_NO_SATA' => finderIssueStorageNoSata,
      'MISSING_COOLER' => finderIssueMissingCooler,
      'NO_ELIGIBLE_OFFER' => finderIssueNoEligibleOffer,
      _ =>
        RegExp(r'^[A-Z][A-Z0-9_]+$').hasMatch(code)
            ? finderIssueGeneric
            : issue,
    };
  }

  String localizedRelativeTime(String value) {
    if (value == 'الآن' || value == 'Just now') return justNow;
    if (value == 'غير معروف' || value == 'Unknown') return unknownTime;
    if (value == 'لم يتم التحقق بعد' || value == 'Not checked yet') {
      return notCheckedYet;
    }
    if (value == 'تم التحقق حديثاً' || value == 'Checked recently') {
      return checkedRecently;
    }
    if (value == 'تم التحقق الآن') return justNow;
    final patterns = <(RegExp, String Function(String))>[
      (RegExp(r'^منذ (\d+) دقيقة$'), (count) => minutesAgo(count)),
      (RegExp(r'^منذ (\d+) ساعة$'), (count) => hoursAgo(count)),
      (RegExp(r'^منذ (\d+) يوم$'), (count) => daysAgo(count)),
      (RegExp(r'^منذ (\d+) شهر$'), (count) => monthsAgo(count)),
      (RegExp(r'^(\d+) minutes ago$'), (count) => minutesAgo(count)),
      (RegExp(r'^(\d+) hours ago$'), (count) => hoursAgo(count)),
      (RegExp(r'^(\d+) days ago$'), (count) => daysAgo(count)),
      (RegExp(r'^(\d+) months ago$'), (count) => monthsAgo(count)),
    ];
    for (final (pattern, format) in patterns) {
      final match = pattern.firstMatch(value);
      if (match != null) return format(match.group(1)!);
    }
    return value;
  }

  String _localizedUsage(String value) => switch (value.toLowerCase()) {
    'gaming' => usageGaming,
    'engineering' => usageProgramming,
    'editing' => usageVideoEditing,
    '3d' => usage3d,
    'student' => laptopUseStudent,
    _ => value,
  };

  String _localizedApiSpec(String value) => switch (value.toLowerCase()) {
    'processor' => specCpu,
    'graphics' => specGpu,
    'memory' => specMemory,
    'storage' => specStorage,
    'display' => specScreen,
    'portability' => priorityPortability,
    'battery' => specBattery,
    _ => value,
  };

  String localizedSpecLabel(String label) => switch (label) {
    'socket' || 'المقبس' => specSocket,
    'sockets' || 'المقابس المدعومة' => specSockets,
    'cores' || 'الأنوية' => specCores,
    'tdp' || 'الاستهلاك' => specTdp,
    'tdp_reference_w' || 'قدرة كارت الشاشة المرجعية' => specGpuReferencePower,
    'minimum_psu_w' || 'الحد الأدنى لمزود الطاقة' => specMinimumPsu,
    'tdp_rating' || 'قدرة التبريد' => specCooling,
    'memory' || 'الذاكرة' => specMemory,
    'vram' || 'ذاكرة كارت الشاشة' => specVram,
    'length_mm' || 'الطول' => specLength,
    'height_mm' || 'الارتفاع' => specHeight,
    'type' || 'النوع' => specType,
    'capacity_gb' || 'السعة' => specCapacity,
    'speed' || 'السرعة' => specSpeed,
    'wattage' || 'القدرة' => specWattage,
    'efficiency' || 'الكفاءة' => specEfficiency,
    'form_factor' || 'الحجم' => specFormFactor,
    'interface' || 'الواجهة' => specInterface,
    'cpu' || 'المعالج' => specCpu,
    'gpu' || 'كارت الشاشة' => specGpu,
    'ram_gb' || 'ram' || 'الرام' || 'الرامات' => specRam,
    'storage_gb' || 'storage' || 'التخزين' => specStorage,
    'screen' || 'display' || 'الشاشة' => specScreen,
    'weight_kg' || 'الوزن' => specWeight,
    'battery_wh' || 'البطارية' => specBattery,
    'max_gpu_mm' || 'أقصى طول لكارت الشاشة' => specMaxGpu,
    'max_cooler_mm' || 'أقصى ارتفاع للمبرد' => specMaxCooler,
    _ => label,
  };

  String localizedProductTagline(String value) {
    final parts = value.split('|');
    if (parts.first == 'category' && parts.length > 1) {
      return _categoryNameFromId(parts[1]);
    }
    if (parts.first == 'priceCoverage' && parts.length > 2) {
      return productPriceCoverage(parts[2], _categoryNameFromId(parts[1]));
    }
    return value;
  }

  String localizedProductDescription(String value) {
    final parts = value.split('|');
    if (parts.first != 'productDescription' || parts.length < 4) {
      return value;
    }
    final name = parts[1];
    final brand = parts[2];
    final count = int.tryParse(parts[3]) ?? 0;
    return count > 0
        ? productAvailableDescription(name, brand, '$count')
        : productDescriptionFallback(name, brand);
  }

  String localizedProductBadge(String value) => switch (value) {
    'productBadgeInStock' => inStock,
    'productBadgeVerifiedPrice' => productBadgeVerifiedPrice,
    'productBadgeBestCoverage' => productBadgeBestCoverage,
    _ => value,
  };

  String localizedMerchantName(String value) =>
      value == 'unknownMerchant' ? unknownMerchant : value;

  String localizedUserName(String value) =>
      value == 'مستخدم تجميعة' ? unknownUser : value;

  String localizedSpecValue(String value) {
    if (value == 'specYes') return specYes;
    if (value == 'specNo') return specNo;
    return !localeName.startsWith('ar') ? value.replaceAll('، ', ', ') : value;
  }

  String localizedProductHighlight(String value) {
    final separator = value.indexOf(':');
    if (separator <= 0) return value;
    final label = value.substring(0, separator).trim();
    final specValue = value.substring(separator + 1).trim();
    return '${localizedSpecLabel(label)}: ${localizedSpecValue(specValue)}';
  }

  String _categoryNameFromId(String id) => switch (id) {
    'cpu' => categoryCpu,
    'gpu' => categoryGpu,
    'motherboard' => categoryMotherboard,
    'ram' => categoryRam,
    'storage' => categoryStorage,
    'psu' => categoryPsu,
    'cooler' => categoryCooler,
    'case' => categoryCase,
    'laptop' => categoryLaptop,
    'prebuilt' => categoryPrebuilt,
    _ => id,
  };
}
