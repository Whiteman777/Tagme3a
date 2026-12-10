import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart' hide FinderResult;
import 'package:tagme3a/core/domain/entities/pc_build.dart';
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/builder/domain/repositories/builder_repository.dart';
import 'package:tagme3a/features/builder/domain/usecases/get_builder_data.dart';
import 'package:tagme3a/features/builder/presentation/bloc/builder_bloc.dart';
import 'package:tagme3a/features/finder/domain/entities/finder_request.dart';
import 'package:tagme3a/features/finder/domain/entities/finder_result.dart';
import 'package:tagme3a/features/finder/domain/repositories/finder_repository.dart';
import 'package:tagme3a/features/finder/presentation/bloc/finder_bloc.dart';
import 'package:tagme3a/features/finder/presentation/bloc/finder_event.dart';
import 'package:tagme3a/features/finder/presentation/bloc/finder_state.dart';
import 'package:tagme3a/features/finder/presentation/pages/device_selection_page.dart';
import 'package:tagme3a/features/finder/presentation/pages/finder_results_page.dart';
import 'package:tagme3a/features/finder/presentation/pages/requirements_page.dart';
import 'package:tagme3a/features/navigation/presentation/cubit/navigation_cubit.dart';
import 'package:tagme3a/features/saved_builds/data/saved_build_repository.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

class _StubFinderRepository implements FinderRepository {
  _StubFinderRepository(this.resultFor);

  final FinderResult Function(FinderRequest request) resultFor;

  @override
  Future<FinderResult> find(FinderRequest request) async => resultFor(request);
}

class _StubBuilderRepository implements BuilderRepository {
  @override
  Future<PcBuild> getInitialBuild() async => const PcBuild(
    parts: {},
    warnings: [],
    compatibility: 100,
    estimatedWatts: 35,
    psuWatts: 0,
  );

  @override
  Future<Map<ComponentSlot, List<BuildPart>>> getOptions() async => const {};
}

Widget _wrap(
  FinderBloc bloc,
  Widget child, {
  Locale locale = const Locale('ar', 'EG'),
}) {
  return BlocProvider<FinderBloc>.value(
    value: bloc,
    child: MaterialApp(
      theme: AppTheme.light,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  testWidgets('desktop RAM preference includes and selects 8 GB', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final bloc = FinderBloc(
      repository: _StubFinderRepository(
        (request) => FinderResult(request: request),
      ),
    );
    addTearDown(bloc.close);
    bloc.add(const FinderDeviceChanged(FinderDevice.desktop));
    await bloc.stream.firstWhere(
      (state) => state.request.device == FinderDevice.desktop,
    );

    await tester.pumpWidget(_wrap(bloc, const RequirementsPage()));
    final ramTile = find.byType(ExpansionTile).first;
    await tester.ensureVisible(ramTile);
    await tester.tap(ramTile);
    await tester.pumpAndSettle();

    expect(find.text('8 GB'), findsOneWidget);
    await tester.tap(find.text('8 GB'));
    await tester.pumpAndSettle();
    expect(bloc.state.request.ram, '8 GB');
  });

  testWidgets('runs the wizard and shows laptop results from the repository', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _StubFinderRepository((request) {
      return FinderResult(
        request: request,
        laptops: const [
          FinderLaptop(
            id: '1',
            name: 'Lenovo LOQ 15IRX9',
            brand: 'Lenovo',
            priceEgp: 55999,
            score: 88,
            specCoverage: 0.6,
            merchantKey: 'sigma',
            specs: ['RTX 4060', '16GB RAM'],
            reasons: ['أداء قوي مقابل السعر'],
          ),
        ],
        fromBackend: true,
      );
    });
    final bloc = FinderBloc(repository: repository);
    addTearDown(bloc.close);

    await tester.pumpWidget(_wrap(bloc, const DeviceSelectionPage()));

    expect(find.text('اختار جهازك المناسب'), findsOneWidget);

    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.textContaining('اختار لابتوب أو كمبيوتر'), findsOneWidget);

    // Let the validation snackbar disappear before touching the sticky CTA.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.tap(find.text('لابتوب'));
    await tester.pumpAndSettle();
    expect(bloc.state.request.device, FinderDevice.laptop);

    await tester.drag(find.byType(ListView).first, const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الألعاب'));
    await tester.pumpAndSettle();
    expect(bloc.state.request.usages, contains(FinderUsage.gaming));

    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    expect(find.text('متطلباتك'), findsOneWidget);
    expect(find.text('أهم أولوية'), findsOneWidget);

    await tester.tap(find.text('اعرض الترشيحات'));
    await tester.pumpAndSettle();

    expect(find.text('ترشيحاتك'), findsOneWidget);
    expect(find.text('Lenovo LOQ 15IRX9'), findsOneWidget);
    expect(find.text('الاختيار الأول'), findsOneWidget);
    expect(find.text('درجة الملاءمة 88/100'), findsOneWidget);
    expect(find.textContaining('الترشيحات مباشرة من خادم'), findsOneWidget);
  });

  testWidgets('finder results labels follow the English locale', (
    tester,
  ) async {
    final bloc = FinderBloc(
      repository: _StubFinderRepository(
        (request) => FinderResult(
          request: request,
          laptops: const [
            FinderLaptop(
              id: '1',
              name: 'Lenovo LOQ 15IRX9',
              brand: 'Lenovo',
              priceEgp: 55999,
              score: 88,
              specCoverage: 0.6,
              merchantKey: 'sigma',
              specs: ['RTX 4060', '16GB RAM'],
              reasons: ['Strong performance for the price'],
            ),
          ],
          fromBackend: true,
        ),
      ),
    );
    addTearDown(bloc.close);
    bloc.add(const FinderDeviceChanged(FinderDevice.laptop));
    bloc.add(const FinderUsageToggled(FinderUsage.gaming));
    await bloc.stream.firstWhere((state) => state.request.isValid);

    await tester.pumpWidget(
      _wrap(bloc, const FinderResultsPage(), locale: const Locale('en')),
    );
    bloc.add(const FinderSubmitted());
    await tester.pumpAndSettle();

    expect(find.text('Your request'), findsOneWidget);
    expect(find.text('Top laptop picks'), findsOneWidget);
    expect(find.text('Top choice'), findsOneWidget);
    expect(find.text('Fit score 88/100'), findsOneWidget);
    expect(find.text('Scored specs 60%'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    expect(find.byTooltip('Edit requirements'), findsOneWidget);
  });

  testWidgets('finder bloc failures are shown in the selected language', (
    tester,
  ) async {
    final bloc = FinderBloc(
      repository: _StubFinderRepository(
        (_) => throw StateError('Arabic backend failure'),
      ),
    );
    addTearDown(bloc.close);
    bloc.add(const FinderDeviceChanged(FinderDevice.laptop));
    bloc.add(const FinderUsageToggled(FinderUsage.gaming));
    await bloc.stream.firstWhere((state) => state.request.isValid);

    await tester.pumpWidget(
      _wrap(bloc, const RequirementsPage(), locale: const Locale('en')),
    );
    bloc.add(const FinderSubmitted());
    await tester.pumpAndSettle();

    expect(
      find.text("Couldn't get recommendations. Please try again."),
      findsOneWidget,
    );
  });

  testWidgets('renders desktop build components from the repository', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _StubFinderRepository((request) {
      return FinderResult(
        request: request,
        lowerBudgetEgp: 65000,
        upperBudgetEgp: 95000,
        minimumBudgetEgp: 55000,
        builds: const [
          FinderBuild(
            totalEgp: 72500,
            compatible: true,
            complete: true,
            estimatedLoadW: 420,
            recommendedPsuW: 600,
            score: 93,
            components: [
              FinderComponent(
                slot: 'cpu',
                name: 'Intel Core i5-13400F',
                brand: 'Intel',
                priceEgp: 9500,
              ),
              FinderComponent(
                slot: 'gpu',
                name: 'RTX 4060 8GB',
                brand: 'NVIDIA',
                priceEgp: 19000,
              ),
              FinderComponent(
                slot: 'case',
                name: 'Darkflash A290',
                brand: 'Darkflash',
                productId: 97,
                priceEgp: 2000,
              ),
            ],
            caseAlternatives: [
              FinderComponent(
                slot: 'case',
                name: 'Darkflash D275M',
                brand: 'Darkflash',
                productId: 98,
                priceEgp: 2500,
              ),
            ],
            gpuAlternatives: [
              FinderBuild(
                totalEgp: 82500,
                compatible: true,
                complete: true,
                estimatedLoadW: 550,
                recommendedPsuW: 750,
                score: 98,
                components: [
                  FinderComponent(
                    slot: 'cpu',
                    name: 'Intel Core i5-13400F',
                    brand: 'Intel',
                    priceEgp: 9500,
                  ),
                  FinderComponent(
                    slot: 'gpu',
                    name: 'RTX 4070 12GB',
                    brand: 'NVIDIA',
                    productId: 99,
                    priceEgp: 29000,
                  ),
                  FinderComponent(
                    slot: 'case',
                    name: 'Darkflash A290',
                    brand: 'Darkflash',
                    productId: 97,
                    priceEgp: 2000,
                  ),
                ],
              ),
            ],
          ),
        ],
        fromBackend: true,
      );
    });
    final bloc = FinderBloc(repository: repository);
    addTearDown(bloc.close);

    bloc.add(const FinderDeviceChanged(FinderDevice.desktop));
    bloc.add(const FinderUsageToggled(FinderUsage.gaming));
    await bloc.stream.firstWhere((state) => state.request.isValid);
    bloc.add(const FinderSubmitted());

    await tester.pumpWidget(_wrap(bloc, const FinderResultsPage()));
    await tester.pumpAndSettle();

    expect(find.text('ترشيحاتك'), findsOneWidget);
    expect(find.textContaining('72,500'), findsOneWidget);
    expect(find.text('Intel Core i5-13400F'), findsOneWidget);
    expect(find.text('RTX 4060 8GB'), findsOneWidget);
    expect(find.text('متوافقة'), findsOneWidget);
    expect(find.text('حالة التجميعة'), findsOneWidget);
    expect(find.text('مكتملة'), findsOneWidget);
    expect(find.text('100%'), findsNothing);
    expect(find.textContaining('65,000'), findsOneWidget);
    expect(find.textContaining('95,000'), findsOneWidget);

    final caseOptions = find.textContaining('خيارات أخرى للصندوق');
    await tester.ensureVisible(caseOptions);
    await tester.tap(caseOptions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Darkflash D275M'));
    await tester.pumpAndSettle();

    expect(find.textContaining('73,000'), findsNWidgets(2));
    expect(find.text('Darkflash D275M'), findsNWidgets(2));

    final gpuOptions = find.textContaining('خيارات أخرى لكارت الشاشة');
    await tester.ensureVisible(gpuOptions);
    await tester.tap(gpuOptions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('RTX 4070 12GB').first);
    await tester.pumpAndSettle();

    expect(find.text('RTX 4070 12GB'), findsNWidgets(2));
    expect(find.textContaining('82,500'), findsNWidgets(2));
    expect(find.text('550W'), findsOneWidget);
    expect(find.text('750W'), findsOneWidget);
  });

  testWidgets('shows the minimum budget when no recommendation fits', (
    tester,
  ) async {
    final bloc = FinderBloc(
      repository: _StubFinderRepository(
        (request) => FinderResult(
          request: request,
          minimumBudgetEgp: 85000,
          fromBackend: true,
        ),
      ),
    );
    addTearDown(bloc.close);

    bloc.add(const FinderDeviceChanged(FinderDevice.desktop));
    bloc.add(const FinderUsageToggled(FinderUsage.gaming));
    await bloc.stream.firstWhere((state) => state.request.isValid);
    bloc.add(const FinderSubmitted());
    await bloc.stream.firstWhere(
      (state) => state.status == FinderStatus.success,
    );

    await tester.pumpWidget(_wrap(bloc, const FinderResultsPage()));
    await tester.pumpAndSettle();

    expect(find.textContaining('85,000'), findsOneWidget);
  });

  testWidgets('explains when a laptop priority has no matching data', (
    tester,
  ) async {
    final bloc = FinderBloc(
      repository: _StubFinderRepository(
        (request) => FinderResult(request: request, fromBackend: true),
      ),
    );
    addTearDown(bloc.close);
    bloc.add(const FinderDeviceChanged(FinderDevice.laptop));
    bloc.add(const FinderUsageToggled(FinderUsage.office));
    bloc.add(const FinderPriorityChanged(FinderPriority.portability));
    await bloc.stream.firstWhere((state) => state.request.isValid);
    bloc.add(const FinderSubmitted());
    await bloc.stream.firstWhere(
      (state) => state.status == FinderStatus.success,
    );

    await tester.pumpWidget(
      _wrap(bloc, const FinderResultsPage(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'No laptops matched all selected preferences. Weight or battery details may be missing for this priority.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('opens a recommendation in the builder without popping the app', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _StubFinderRepository((request) {
      return FinderResult(
        request: request,
        builds: const [
          FinderBuild(
            totalEgp: 70000,
            compatible: true,
            complete: true,
            components: [
              FinderComponent(
                slot: 'cpu',
                name: 'AMD Ryzen 5 7600',
                brand: 'AMD',
                productId: 1,
                model: 'Ryzen 5 7600',
                priceEgp: 9000,
              ),
              FinderComponent(
                slot: 'motherboard',
                name: 'ASUS B850 Motherboard',
                brand: 'ASUS',
                productId: 2,
                model: 'B850',
                priceEgp: 10000,
              ),
              FinderComponent(
                slot: 'ram',
                name: 'Crucial DDR5 16GB',
                brand: 'Crucial',
                productId: 3,
                priceEgp: 5000,
              ),
              FinderComponent(
                slot: 'gpu',
                name: 'ASUS RTX 3050',
                brand: 'ASUS',
                productId: 4,
                priceEgp: 17000,
              ),
              FinderComponent(
                slot: 'storage',
                name: 'NVMe SSD',
                brand: 'Addlink',
                productId: 5,
                priceEgp: 3500,
              ),
              FinderComponent(
                slot: 'case',
                name: 'ASUS A31 PLUS Case',
                brand: 'ASUS',
                productId: 6,
                priceEgp: 5200,
              ),
              FinderComponent(
                slot: 'cooler',
                name: 'DeepCool AK400',
                brand: 'DeepCool',
                productId: 7,
                priceEgp: 1200,
              ),
              FinderComponent(
                slot: 'psu',
                name: 'ASUS Prime 750W',
                brand: 'ASUS',
                productId: 8,
                priceEgp: 4500,
              ),
            ],
          ),
        ],
        fromBackend: true,
      );
    });
    final finderBloc = FinderBloc(repository: repository)
      ..add(const FinderDeviceChanged(FinderDevice.desktop))
      ..add(const FinderUsageToggled(FinderUsage.gaming));
    addTearDown(finderBloc.close);
    await finderBloc.stream.firstWhere((state) => state.request.isValid);
    finderBloc.add(const FinderSubmitted());
    await finderBloc.stream.firstWhere(
      (state) => state.status == FinderStatus.success,
    );

    final builderRepository = _StubBuilderRepository();
    final builderBloc = BuilderBloc(
      getInitialBuild: GetInitialBuild(builderRepository),
      getBuildOptions: GetBuildOptions(builderRepository),
    );
    addTearDown(builderBloc.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: finderBloc),
          BlocProvider.value(value: builderBloc),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('ar', 'EG'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FinderResultsPage(),
                    ),
                  ),
                  child: const Text('Show results'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();
    final saveButton = find.text('اعجبني واحفظ');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    expect(find.text('احفظ التجميعة'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final openButton = find.text('افتح التجميعة في المُجمّع');
    await tester.ensureVisible(openButton);
    await tester.pumpAndSettle();
    await tester.tap(openButton);
    await tester.pumpAndSettle();

    expect(find.text('AMD Ryzen 5 7600'), findsOneWidget);
    expect(find.text('8 من 8'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saving a recommended laptop returns to the home route', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final savedBuildStorage = <String, String>{};
    final savedBuildRepository = SavedBuildRepository(
      tokenProvider: () async => null,
      readPreference: (key) async => savedBuildStorage[key],
      writePreference: (key, value) async => savedBuildStorage[key] = value,
    );

    final bloc = FinderBloc(
      repository: _StubFinderRepository(
        (request) => FinderResult(
          request: request,
          laptops: const [
            FinderLaptop(
              id: 'laptop-1',
              name: 'Lenovo LOQ 15IRX9',
              brand: 'Lenovo',
              priceEgp: 55999,
              score: 88,
              reasons: ['Strong performance'],
            ),
          ],
        ),
      ),
    );
    final navigationCubit = NavigationCubit()
      ..select(NavigationCubit.buildsTab);
    addTearDown(bloc.close);
    addTearDown(navigationCubit.close);

    bloc.add(const FinderDeviceChanged(FinderDevice.laptop));
    bloc.add(const FinderUsageToggled(FinderUsage.gaming));
    await bloc.stream.firstWhere((state) => state.request.isValid);
    bloc.add(const FinderSubmitted());
    await bloc.stream.firstWhere(
      (state) => state.status == FinderStatus.success,
    );

    await tester.pumpWidget(
      RepositoryProvider<SavedBuildRepository>.value(
        value: savedBuildRepository,
        child: BlocProvider<FinderBloc>.value(
          value: bloc,
          child: BlocProvider<NavigationCubit>.value(
            value: navigationCubit,
            child: MaterialApp(
              theme: AppTheme.light,
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) => Scaffold(
                  body: const Center(child: Text('Home route')),
                  floatingActionButton: FloatingActionButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const FinderResultsPage(),
                      ),
                    ),
                    child: const Icon(Icons.search),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lenovo LOQ 15IRX9'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save to favorites'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.text("Couldn't save the laptop. Please try again."),
      findsNothing,
    );
    expect(find.text('Home route'), findsOneWidget);
    expect(navigationCubit.state, NavigationCubit.homeTab);
  });
}
