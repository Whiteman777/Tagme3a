import '../../../../core/domain/entities/pc_build.dart';

class BuildCalculator {
  const BuildCalculator();

  PcBuild recalculate(Map<ComponentSlot, BuildPart> parts) {
    final warnings = <BuildWarning>[];
    final cpu = parts[ComponentSlot.cpu];
    final motherboard = parts[ComponentSlot.motherboard];
    final ram = parts[ComponentSlot.ram];
    final gpu = parts[ComponentSlot.gpu];
    final pcCase = parts[ComponentSlot.pcCase];
    final cooler = parts[ComponentSlot.cooler];
    final psu = parts[ComponentSlot.psu];
    final storage = parts[ComponentSlot.storage];

    _checkCpuAndMotherboard(cpu, motherboard, warnings);
    _checkMemory(cpu, motherboard, ram, warnings);
    _checkMotherboardAndCase(motherboard, pcCase, warnings);
    _checkGpuAndCase(gpu, pcCase, warnings);
    _checkCooler(cpu, pcCase, cooler, warnings);
    _checkStorage(motherboard, storage, warnings);

    final estimatedWatts =
        75 + parts.values.fold<int>(0, (sum, part) => sum + part.powerDraw);
    if (cpu != null && gpu != null) {
      final cpuPower = _specInt(cpu, const [
        'tdp',
        'power_draw_w',
        'wattage',
        'power_draw',
        'power',
      ]);
      final gpuPower = _specInt(gpu, const [
        'tdp',
        'power_draw_w',
        'wattage',
        'power_draw',
        'power',
      ]);
      final gpuReferencePower = _specInt(gpu, const ['tdp_reference_w']);
      if (cpuPower == null || (gpuPower == null && gpuReferencePower == null)) {
        warnings.add(
          _issue('POWER_ESTIMATE_INCOMPLETE', BuildIssueSeverity.warning),
        );
      }
    }

    if (psu == null) {
      warnings.add(
        const BuildWarning(
          id: 'psu-missing',
          severity: BuildIssueSeverity.info,
          title: 'partsCompatibility',
          message: 'psu-missing',
        ),
      );
    } else {
      final psuWattage =
          psu.wattage ??
          _specInt(psu, const ['wattage', 'power_w', 'watts', 'watt']);
      if (psuWattage == null) {
        warnings.add(_issue('PSU_WATTAGE_UNKNOWN', BuildIssueSeverity.warning));
      } else if (gpu != null && psuWattage < minimumRecommendedPsuW(parts)) {
        warnings.add(
          const BuildWarning(
            id: 'PSU_UNDERSIZED',
            severity: BuildIssueSeverity.error,
            title: 'partsCompatibility',
            message: 'PSU_UNDERSIZED',
            actionLabel: 'buildPsuUpgrade',
            fixPartId: 'psu-rm850x',
          ),
        );
      }
    }

    _checkGpuPowerConnectors(gpu, psu, warnings);

    warnings.sort((a, b) {
      final severity = _severityRank(a.severity)
          .compareTo(_severityRank(b.severity));
      return severity != 0 ? severity : a.id.compareTo(b.id);
    });

    final penalty = warnings.fold<int>(0, (sum, warning) {
      return sum +
          switch (warning.severity) {
            BuildIssueSeverity.error => 20,
            BuildIssueSeverity.warning => 6,
            BuildIssueSeverity.info => 2,
          };
    });

    final psuWatts = psu?.wattage ?? 0;
    return PcBuild(
      parts: Map.unmodifiable(parts),
      warnings: List.unmodifiable(warnings),
      compatibility: (100 - penalty).clamp(0, 100),
      estimatedWatts: estimatedWatts,
      psuWatts: psuWatts,
      isBalanced: warnings.isEmpty && parts.length >= 6,
    );
  }

  int minimumRecommendedPsuW(Map<ComponentSlot, BuildPart> parts) {
    final estimatedWatts =
        75 + parts.values.fold<int>(0, (sum, part) => sum + part.powerDraw);
    final headroomWatts = (estimatedWatts * 13 + 9) ~/ 10;
    final calculatedMinimumW = ((headroomWatts + 49) ~/ 50) * 50;
    final gpu = parts[ComponentSlot.gpu];
    final gpuMinimumW =
        gpu?.minimumPsuW ??
        (gpu == null ? 0 : _specInt(gpu, const ['minimum_psu_w']) ?? 0);
    return [
      300,
      calculatedMinimumW,
      gpuMinimumW,
    ].reduce((a, b) => a > b ? a : b);
  }

  void _checkCpuAndMotherboard(
    BuildPart? cpu,
    BuildPart? motherboard,
    List<BuildWarning> warnings,
  ) {
    if (cpu == null || motherboard == null) return;
    final cpuSocket = _socket(_spec(cpu, const ['socket', 'cpu_socket']));
    final boardSocket = _socket(
      _spec(motherboard, const ['socket', 'cpu_socket', 'socket_type']),
    );
    if (cpuSocket == null || boardSocket == null) {
      warnings.add(_issue('CPU_SOCKET_UNKNOWN', BuildIssueSeverity.warning));
    } else if (cpuSocket != boardSocket) {
      warnings.add(_issue('CPU_SOCKET_MISMATCH', BuildIssueSeverity.error));
    }
  }

  void _checkMemory(
    BuildPart? cpu,
    BuildPart? motherboard,
    BuildPart? ram,
    List<BuildWarning> warnings,
  ) {
    final boardMemory = _memoryTypes(
      _spec(motherboard, const ['memory', 'memory_type', 'ram_type']),
    );
    final cpuMemory = _memoryTypes(
      _spec(cpu, const ['memory', 'memory_type', 'ram_type']),
    );
    final ramMemory = _memoryTypes(
      _spec(ram, const ['type', 'memory_type', 'ddr', 'ram_type']),
    );

    if (boardMemory.isNotEmpty &&
        ramMemory.isNotEmpty &&
        boardMemory.intersection(ramMemory).isEmpty) {
      warnings.add(_issue('RAM_TYPE_MISMATCH', BuildIssueSeverity.error));
    }
    if (boardMemory.isNotEmpty &&
        cpuMemory.isNotEmpty &&
        boardMemory.intersection(cpuMemory).isEmpty) {
      warnings.add(_issue('CPU_MEMORY_MISMATCH', BuildIssueSeverity.error));
    }
    if (ram != null && ramMemory.isEmpty) {
      warnings.add(_issue('RAM_TYPE_UNKNOWN', BuildIssueSeverity.warning));
    }
  }

  void _checkMotherboardAndCase(
    BuildPart? motherboard,
    BuildPart? pcCase,
    List<BuildWarning> warnings,
  ) {
    if (motherboard == null || pcCase == null) return;
    final boardFormFactor = _motherboardFormFactor(motherboard);
    if (boardFormFactor == null) {
      warnings.add(
        _issue('MOTHERBOARD_FORM_FACTOR_UNKNOWN', BuildIssueSeverity.warning),
      );
      return;
    }

    final supportedFormFactors = _formFactors(
      _spec(pcCase, const [
        'supported_form_factors',
        'form_factors',
        'motherboard_form_factors',
      ]),
    );
    final caseFormFactor = _caseFormFactor(pcCase);
    final fits = supportedFormFactors.isNotEmpty
        ? supportedFormFactors.contains(boardFormFactor)
        : caseFormFactor == null
        ? null
        : _formFactorRank[caseFormFactor]! >= _formFactorRank[boardFormFactor]!;

    if (fits == false) {
      warnings.add(
        _issue('CASE_FORM_FACTOR_MISMATCH', BuildIssueSeverity.error),
      );
    } else if (fits == null) {
      warnings.add(
        _issue('CASE_FORM_FACTOR_UNKNOWN', BuildIssueSeverity.warning),
      );
    }
  }

  void _checkGpuAndCase(
    BuildPart? gpu,
    BuildPart? pcCase,
    List<BuildWarning> warnings,
  ) {
    if (gpu == null || pcCase == null) return;
    final gpuLength = _specInt(gpu, const [
      'length_mm',
      'length',
      'card_length_mm',
    ]);
    final maxGpuLength = _specInt(pcCase, const [
      'max_gpu_mm',
      'gpu_max_length_mm',
      'max_gpu_length_mm',
    ]);
    if (gpuLength != null && maxGpuLength != null && gpuLength > maxGpuLength) {
      warnings.add(_issue('GPU_TOO_LONG', BuildIssueSeverity.error));
    }
  }

  void _checkCooler(
    BuildPart? cpu,
    BuildPart? pcCase,
    BuildPart? cooler,
    List<BuildWarning> warnings,
  ) {
    if (cooler == null) return;

    final cpuSocket = _socket(_spec(cpu, const ['socket', 'cpu_socket']));
    final coolerSockets = _socketSet(
      _spec(cooler, const ['sockets', 'socket', 'cpu_sockets']),
    );
    if (cpu != null && cpuSocket != null) {
      if (coolerSockets.isEmpty) {
        warnings.add(
          _issue('COOLER_SOCKET_UNKNOWN', BuildIssueSeverity.warning),
        );
      } else if (!coolerSockets.contains(cpuSocket)) {
        warnings.add(
          _issue('COOLER_SOCKET_MISMATCH', BuildIssueSeverity.error),
        );
      }
    }

    if (pcCase != null) {
      final coolerHeight = _specInt(cooler, const [
        'height_mm',
        'height',
        'cooler_height_mm',
      ]);
      final maxCoolerHeight = _specInt(pcCase, const [
        'max_cooler_mm',
        'cooler_max_height_mm',
      ]);
      if (coolerHeight != null &&
          maxCoolerHeight != null &&
          coolerHeight > maxCoolerHeight) {
        warnings.add(_issue('COOLER_TOO_TALL', BuildIssueSeverity.error));
      }
    }

    if (cpu != null) {
      final coolerTdp = _specInt(cooler, const [
        'tdp_rating',
        'tdp',
        'max_tdp',
      ]);
      final cpuTdp = _specInt(cpu, const [
        'tdp',
        'power_draw_w',
        'wattage',
        'power_draw',
        'power',
      ]);
      if (coolerTdp != null && cpuTdp != null && coolerTdp < cpuTdp) {
        warnings.add(_issue('COOLER_UNDERSIZED', BuildIssueSeverity.error));
      }
    }
  }

  void _checkStorage(
    BuildPart? motherboard,
    BuildPart? storage,
    List<BuildWarning> warnings,
  ) {
    if (motherboard == null || storage == null) return;
    final interface = _storageInterface(
      _spec(storage, const [
        'interface',
        'bus',
        'connection',
        'storage_interface',
      ]),
    );
    final m2Slots = _specInt(motherboard, const [
      'm2_slots',
      'm2_slot_count',
      'm2',
    ]);
    final sataPorts = _specInt(motherboard, const [
      'sata_ports',
      'sata_port_count',
      'sata',
    ]);
    if (interface == 'NVME' && m2Slots != null && m2Slots <= 0) {
      warnings.add(_issue('STORAGE_NO_M2', BuildIssueSeverity.error));
    }
    if (interface == 'SATA' && sataPorts != null && sataPorts <= 0) {
      warnings.add(_issue('STORAGE_NO_SATA', BuildIssueSeverity.error));
    }
  }

  void _checkGpuPowerConnectors(
    BuildPart? gpu,
    BuildPart? psu,
    List<BuildWarning> warnings,
  ) {
    if (gpu == null || psu == null) return;
    final required = _connectorCounts(
      _spec(gpu, const [
        'required_power_connectors',
        'gpu_power_connectors',
        'power_connectors',
      ]),
    );
    final available = _connectorCounts(
      _spec(psu, const [
        'available_pcie_connectors',
        'pcie_connectors',
        'gpu_connectors',
      ]),
    );
    if (required.isEmpty || available.isEmpty) return;
    if (required.entries.any(
      (entry) => (available[entry.key] ?? 0) < entry.value,
    )) {
      warnings.add(_issue('PSU_CONNECTOR_MISMATCH', BuildIssueSeverity.error));
    }
  }

  BuildWarning _issue(String id, BuildIssueSeverity severity) => BuildWarning(
    id: id,
    severity: severity,
    title: 'partsCompatibility',
    message: id,
  );

  int? _specInt(BuildPart? part, List<String> names) =>
      _int(_spec(part, names));

  String? _spec(BuildPart? part, List<String> names) {
    if (part == null) return null;
    for (final name in names) {
      for (final entry in part.specs.entries) {
        if (entry.key.toLowerCase() == name && entry.value.trim().isNotEmpty) {
          return entry.value;
        }
      }
    }
    return null;
  }

  int? _int(String? value) {
    if (value == null) return null;
    final match = RegExp(r'-?\d+').firstMatch(value);
    return match == null ? null : int.tryParse(match.group(0)!);
  }

  String? _socket(String? value) {
    if (value == null) return null;
    final match = _socketPattern.firstMatch(value);
    return match
        ?.group(0)
        ?.replaceAll(RegExp(r'[^A-Z0-9]', caseSensitive: false), '')
        .toUpperCase();
  }

  Set<String> _socketSet(String? value) {
    if (value == null) return const {};
    return {
      for (final match in _socketPattern.allMatches(value))
        match
            .group(0)!
            .replaceAll(RegExp(r'[^A-Z0-9]', caseSensitive: false), '')
            .toUpperCase(),
    };
  }

  Set<String> _memoryTypes(String? value) {
    if (value == null) return const {};
    return {
      for (final match in RegExp(
        r'DDR\s*[45]',
        caseSensitive: false,
      ).allMatches(value))
        match.group(0)!.replaceAll(RegExp(r'\s'), '').toUpperCase(),
    };
  }

  String? _formFactor(String? value) {
    if (value == null) return null;
    final factors = _formFactors(value);
    return factors.isEmpty ? null : factors.first;
  }

  String? _motherboardFormFactor(BuildPart? motherboard) {
    if (motherboard == null) return null;
    final fromSpecs = _formFactor(
      _spec(motherboard, const ['form_factor', 'board_form_factor']),
    );
    if (fromSpecs != null) return fromSpecs;

    final fromName = _formFactor(motherboard.name);
    if (fromName != null) return fromName;
    return RegExp(
          r'\b[ABHZX]\d{3}M\b',
          caseSensitive: false,
        ).hasMatch(motherboard.name)
        ? 'MATX'
        : null;
  }

  String? _caseFormFactor(BuildPart? pcCase) {
    if (pcCase == null) return null;
    final fromName = _formFactor(pcCase.name);
    if (fromName != null) return fromName;
    return _formFactor(
      _spec(pcCase, const ['form_factor', 'case_form_factor']),
    );
  }

  Set<String> _formFactors(String? value) {
    if (value == null) return const {};
    return {
      for (final match in _formFactorPattern.allMatches(value))
        _normalizeFormFactor(match.group(0)!),
    };
  }

  String? _storageInterface(String? value) {
    if (value == null) return null;
    final normalized = value.toLowerCase();
    if (normalized.contains('nvme') ||
        normalized.contains('m.2') ||
        normalized.contains('m2')) {
      return 'NVME';
    }
    if (normalized.contains('sata')) return 'SATA';
    return null;
  }

  Map<String, int> _connectorCounts(String? value) {
    if (value == null) return const {};
    final result = <String, int>{};
    for (final match in _connectorPattern.allMatches(value)) {
      final type = _normalizeConnector(match.group(2)!);
      final count = int.tryParse(match.group(1) ?? '') ?? 1;
      result.update(type, (current) => current + count, ifAbsent: () => count);
    }
    return result;
  }

  String _normalizeConnector(String value) {
    final normalized = value.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9+]'),
      '',
    );
    if (normalized.contains('12v2x6')) return '12v2x6';
    if (normalized.contains('12vhpwr') || normalized.contains('16pin')) {
      return '12vhpwr';
    }
    if (normalized.contains('6+2') || normalized.contains('8pin')) {
      return '8pin';
    }
    return '6pin';
  }

  int _severityRank(BuildIssueSeverity severity) => switch (severity) {
    BuildIssueSeverity.error => 0,
    BuildIssueSeverity.warning => 1,
    BuildIssueSeverity.info => 2,
  };
}

const _socketPatternSource =
    r'\b(?:AM\s*\d{1,3}|LGA\s*\d{4,5}|TR4|STRX4|SWRX8)\b';
final _socketPattern = RegExp(_socketPatternSource, caseSensitive: false);
final _formFactorPattern = RegExp(
  r'E[\s-]?ATX|MICRO[\s-]?ATX|M[\s-]?ATX|MINI[\s-]?ITX|ITX|ATX',
  caseSensitive: false,
);
const _formFactorRank = {'ITX': 1, 'MATX': 2, 'ATX': 3, 'EATX': 4};
final _connectorPattern = RegExp(
  r'(?:(\d+)\s*[x×]\s*)?(?:pcie[\s-]*)?(12v[\s-]*(?:2x6|hpwr)?|16[\s-]*pin|6\s*\+\s*2[\s-]*pin|8[\s-]*pin|6[\s-]*pin)',
  caseSensitive: false,
);

String _normalizeFormFactor(String value) {
  final normalized = value.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
  if (normalized == 'EATX') return 'EATX';
  if (normalized == 'MICROATX' || normalized == 'MATX') return 'MATX';
  if (normalized == 'MINIITX' || normalized == 'ITX') return 'ITX';
  return 'ATX';
}
