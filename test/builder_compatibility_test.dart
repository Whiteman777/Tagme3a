import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/pc_build.dart';
import 'package:tagme3a/core/presentation/load_status.dart';
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/builder/domain/repositories/builder_repository.dart';
import 'package:tagme3a/features/builder/domain/usecases/get_builder_data.dart';
import 'package:tagme3a/features/builder/presentation/bloc/builder_bloc.dart';
import 'package:tagme3a/features/builder/presentation/bloc/builder_event.dart';
import 'package:tagme3a/features/builder/presentation/pages/builder_page.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

class _BuilderRepository implements BuilderRepository {
  _BuilderRepository(this.options);

  final Map<ComponentSlot, List<BuildPart>> options;

  @override
  Future<PcBuild> getInitialBuild() async => const PcBuild(
    parts: {},
    warnings: [],
    compatibility: 100,
    estimatedWatts: 75,
    psuWatts: 0,
  );

  @override
  Future<Map<ComponentSlot, List<BuildPart>>> getOptions() async => options;
}

BuildPart _part({
  required ComponentSlot slot,
  required String id,
  required String name,
  int? backendId,
  String? imageUrl,
  Map<String, String> specs = const {},
}) {
  return BuildPart(
    id: id,
    backendId: backendId,
    slot: slot,
    name: name,
    brand: 'Test',
    specLine: name,
    price: 10000,
    stores: 1,
    powerDraw: 100,
    imageUrl: imageUrl,
    specs: specs,
  );
}

BuilderBloc _bloc(Map<ComponentSlot, List<BuildPart>> options) {
  final repository = _BuilderRepository(options);
  return BuilderBloc(
    getInitialBuild: GetInitialBuild(repository),
    getBuildOptions: GetBuildOptions(repository),
  );
}

Widget _app(BuilderBloc bloc) {
  return BlocProvider.value(
    value: bloc,
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const BuilderPage(),
    ),
  );
}

void main() {
  test(
    'hydrates product photo and specs when loading a recommendation',
    () async {
      final catalogPart = _part(
        slot: ComponentSlot.cpu,
        id: 'cpu-1',
        name: 'AM5 CPU',
        imageUrl: 'https://images.example.test/cpu.jpg',
        specs: const {'socket': 'AM5', 'tdp': '65 W'},
      );
      final bloc = _bloc({
        ComponentSlot.cpu: [catalogPart],
      });
      addTearDown(bloc.close);

      bloc.add(
        BuilderBuildLoaded({
          ComponentSlot.cpu: _part(
            slot: ComponentSlot.cpu,
            id: 'cpu-1',
            name: 'AM5 CPU',
          ),
        }),
      );
      final state = await bloc.stream.firstWhere(
        (state) => state.build?.parts[ComponentSlot.cpu]?.imageUrl != null,
      );

      expect(
        state.build!.parts[ComponentSlot.cpu]!.imageUrl,
        'https://images.example.test/cpu.jpg',
      );
      expect(state.build!.parts[ComponentSlot.cpu]!.specs['socket'], 'AM5');
    },
  );

  test(
    'merges saved snapshot specs with catalog data by backend product ID',
    () async {
      final options = {
        ComponentSlot.cpu: [
          _part(
            slot: ComponentSlot.cpu,
            id: 'ryzen-5700',
            backendId: 12,
            name: 'AMD Ryzen 7 5700',
            specs: const {'socket': 'AM4', 'tdp': '65 W'},
          ),
        ],
        ComponentSlot.motherboard: [
          _part(
            slot: ComponentSlot.motherboard,
            id: 'b550-board',
            backendId: 13,
            name: 'B550 AM4 DDR4',
            specs: const {'socket': 'AM4', 'memory': 'DDR4'},
          ),
        ],
        ComponentSlot.ram: [
          _part(
            slot: ComponentSlot.ram,
            id: 'ddr4-ram',
            backendId: 14,
            name: '8 GB DDR4 RAM',
            specs: const {'type': 'DDR4'},
          ),
        ],
        ComponentSlot.gpu: [
          _part(
            slot: ComponentSlot.gpu,
            id: 'rx-9070',
            backendId: 15,
            name: 'Radeon RX 9070',
            specs: const {'tdp_reference_w': '220 W'},
          ),
        ],
      };
      final bloc = _bloc(options);
      addTearDown(bloc.close);

      bloc.add(
        BuilderBuildLoaded({
          ComponentSlot.cpu: _part(
            slot: ComponentSlot.cpu,
            id: '12',
            backendId: 12,
            name: 'AMD Ryzen 7 5700',
            specs: const {'cores': '8'},
          ),
          ComponentSlot.motherboard: _part(
            slot: ComponentSlot.motherboard,
            id: '13',
            backendId: 13,
            name: 'B550 AM4 DDR4',
            specs: const {'chipset': 'B550'},
          ),
          ComponentSlot.ram: _part(
            slot: ComponentSlot.ram,
            id: '14',
            backendId: 14,
            name: '8 GB DDR4 RAM',
            specs: const {'capacity_gb': '8'},
          ),
          ComponentSlot.gpu: _part(
            slot: ComponentSlot.gpu,
            id: '15',
            backendId: 15,
            name: 'Radeon RX 9070',
            specs: const {'vram': '16 GB'},
          ),
        }),
      );
      final state = await bloc.stream.firstWhere(
        (state) =>
            state.build?.parts[ComponentSlot.cpu]?.specs['socket'] == 'AM4',
      );

      expect(
        state.build!.parts[ComponentSlot.motherboard]!.specs['memory'],
        'DDR4',
      );
      expect(state.build!.parts[ComponentSlot.ram]!.specs['type'], 'DDR4');
      expect(
        state.build!.parts[ComponentSlot.gpu]!.specs['tdp_reference_w'],
        '220 W',
      );
      expect(
        state.build!.warnings.map((warning) => warning.id),
        isNot(contains('CPU_SOCKET_UNKNOWN')),
      );
      expect(
        state.build!.warnings.map((warning) => warning.id),
        isNot(contains('RAM_TYPE_UNKNOWN')),
      );
      expect(
        state.build!.warnings.map((warning) => warning.id),
        isNot(contains('POWER_ESTIMATE_INCOMPLETE')),
      );
    },
  );

  test('rechecks compatibility when a CPU is replaced', () async {
    final bloc = _bloc(const {});
    addTearDown(bloc.close);
    bloc.add(
      BuilderBuildLoaded({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'am5-cpu',
          name: 'AM5 CPU',
          imageUrl: 'https://images.example.test/am5.jpg',
          specs: const {'socket': 'AM5'},
        ),
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'am5-board',
          name: 'AM5 board',
          imageUrl: 'https://images.example.test/board.jpg',
          specs: const {'socket': 'AM5'},
        ),
      }),
    );
    final compatibleState = await bloc.stream.firstWhere(
      (state) =>
          state.build?.parts[ComponentSlot.cpu]?.id == 'am5-cpu' &&
          state.build?.parts[ComponentSlot.motherboard]?.id == 'am5-board',
    );
    expect(
      compatibleState.build!.warnings.map((warning) => warning.id),
      isNot(contains('CPU_SOCKET_MISMATCH')),
    );

    bloc.add(
      BuilderPartSelected(
        slot: ComponentSlot.cpu,
        part: _part(
          slot: ComponentSlot.cpu,
          id: 'am4-cpu',
          name: 'AM4 CPU',
          imageUrl: 'https://images.example.test/am4.jpg',
          specs: const {'socket': 'AM4'},
        ),
      ),
    );
    final incompatibleState = await bloc.stream.firstWhere(
      (state) =>
          state.build?.warnings.any(
            (warning) => warning.id == 'CPU_SOCKET_MISMATCH',
          ) ??
          false,
    );

    expect(incompatibleState.build!.compatibility, lessThan(100));
  });

  test(
    'auto-optimization selects socket- and memory-compatible parts',
    () async {
      final bloc = _bloc({
        ComponentSlot.cpu: [
          _part(
            slot: ComponentSlot.cpu,
            id: 'am5-cpu',
            name: 'Ryzen AM5 CPU',
            specs: const {'socket': 'AM5', 'memory': 'DDR5'},
          ),
        ],
        ComponentSlot.motherboard: [
          _part(
            slot: ComponentSlot.motherboard,
            id: 'intel-board',
            name: 'Intel LGA1700 DDR4 board',
            specs: const {
              'socket': 'LGA1700',
              'memory': 'DDR4',
              'form_factor': 'MATX',
            },
          ),
          _part(
            slot: ComponentSlot.motherboard,
            id: 'am5-board',
            name: 'AM5 DDR5 board',
            specs: const {
              'socket': 'AM5',
              'memory': 'DDR5',
              'form_factor': 'MATX',
            },
          ),
        ],
        ComponentSlot.ram: [
          _part(
            slot: ComponentSlot.ram,
            id: 'ddr4-ram',
            name: 'DDR4 RAM',
            specs: const {'type': 'DDR4'},
          ),
          _part(
            slot: ComponentSlot.ram,
            id: 'ddr5-ram',
            name: 'DDR5 RAM',
            specs: const {'type': 'DDR5'},
          ),
        ],
        ComponentSlot.pcCase: [
          _part(
            slot: ComponentSlot.pcCase,
            id: 'matx-case',
            name: 'D275M M-ATX Case',
            specs: const {'form_factor': 'ATX'},
          ),
        ],
        ComponentSlot.cooler: [
          _part(
            slot: ComponentSlot.cooler,
            id: 'unverified-cooler',
            name: 'Cooler with unknown sockets',
          ),
          _part(
            slot: ComponentSlot.cooler,
            id: 'am5-cooler',
            name: 'AM5-compatible cooler',
            specs: const {'sockets': 'AM5'},
          ),
        ],
      });
      addTearDown(bloc.close);

      bloc.add(const BuilderStarted());
      await bloc.stream.firstWhere((state) => state.build != null);
      bloc.add(const BuilderAutoOptimizeRequested());
      final optimizedState = await bloc.stream.firstWhere(
        (state) => state.build?.parts[ComponentSlot.ram]?.id == 'ddr5-ram',
      );

      expect(
        optimizedState.build!.parts[ComponentSlot.motherboard]?.id,
        'am5-board',
      );
      expect(
        optimizedState.build!.parts[ComponentSlot.cooler]?.id,
        'am5-cooler',
      );
      expect(
        optimizedState.build!.warnings.map((warning) => warning.id),
        isNot(contains('COOLER_SOCKET_UNKNOWN')),
      );
      expect(
        optimizedState.build!.warnings.where(
          (warning) => warning.severity == BuildIssueSeverity.error,
        ),
        isEmpty,
      );
    },
  );

  testWidgets('compatibility details arrow opens the compatibility report', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final bloc = _bloc(const {});
    addTearDown(bloc.close);
    bloc.add(
      BuilderBuildLoaded({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'am4-cpu',
          name: 'AM4 CPU',
          imageUrl: 'https://images.example.test/am4.jpg',
          specs: const {'socket': 'AM4'},
        ),
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'am5-board',
          name: 'AM5 board',
          imageUrl: 'https://images.example.test/am5.jpg',
          specs: const {'socket': 'AM5'},
        ),
      }),
    );
    await bloc.stream.firstWhere(
      (state) =>
          state.build?.warnings.any(
            (warning) => warning.id == 'CPU_SOCKET_MISMATCH',
          ) ??
          false,
    );

    await tester.pumpWidget(_app(bloc));
    await tester.pump();

    expect(bloc.state.build!.completedSlots, 2);
    final detailsButton = find.byKey(
      const Key('builder-compatibility-details'),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -1800));
    await tester.pump();
    expect(detailsButton, findsOneWidget);
    await tester.tap(detailsButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('The processor and motherboard sockets are incompatible.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('replaces an incompatible board from its warning card', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final oldBoard = _part(
      slot: ComponentSlot.motherboard,
      id: 'am5-board',
      name: 'AM5 board',
      imageUrl: 'https://images.example.test/am5-board.jpg',
      specs: const {'socket': 'AM5'},
    );
    final compatibleBoard = _part(
      slot: ComponentSlot.motherboard,
      id: 'am4-board',
      name: 'AM4 board',
      imageUrl: 'https://images.example.test/am4-board.jpg',
      specs: const {'socket': 'AM4'},
    );
    final bloc = _bloc({
      ComponentSlot.motherboard: [oldBoard, compatibleBoard],
    });
    addTearDown(bloc.close);

    bloc.add(const BuilderStarted());
    await bloc.stream.firstWhere(
      (state) =>
          state.status == LoadStatus.success &&
          state.options[ComponentSlot.motherboard]?.isNotEmpty == true,
    );
    bloc.add(
      BuilderBuildLoaded({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'am4-cpu',
          name: 'AM4 CPU',
          imageUrl: 'https://images.example.test/am4-cpu.jpg',
          specs: const {'socket': 'AM4'},
        ),
        ComponentSlot.motherboard: oldBoard,
      }),
    );
    await bloc.stream.firstWhere(
      (state) =>
          state.build?.warnings.any(
            (warning) => warning.id == 'CPU_SOCKET_MISMATCH',
          ) ??
          false,
    );

    await tester.pumpWidget(_app(bloc));
    await tester.pumpAndSettle();
    final replaceButton = find.byKey(
      const Key('builder-replace-CPU_SOCKET_MISMATCH'),
    );
    await tester.scrollUntilVisible(
      replaceButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(replaceButton);
    await tester.pumpAndSettle();

    expect(bloc.state.build!.parts[ComponentSlot.motherboard]?.id, 'am4-board');
    expect(
      bloc.state.build!.warnings.map((warning) => warning.id),
      isNot(contains('CPU_SOCKET_MISMATCH')),
    );
    expect(tester.takeException(), isNull);
  });
}
