import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/pc_build.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/core/presentation/load_status.dart';
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/builder/domain/repositories/builder_repository.dart';
import 'package:tagme3a/features/builder/domain/usecases/get_builder_data.dart';
import 'package:tagme3a/features/builder/presentation/bloc/builder_bloc.dart';
import 'package:tagme3a/features/builder/presentation/bloc/builder_event.dart';
import 'package:tagme3a/features/builder/presentation/widgets/add_to_build_sheet.dart';
import 'package:tagme3a/features/saved_builds/data/saved_build_repository.dart';
import 'package:tagme3a/features/saved_builds/domain/saved_build.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

const _newGpu = Product(
  id: '20',
  backendId: 20,
  name: 'New graphics card',
  brand: 'Brand',
  category: ProductCategory.gpu,
  tagline: 'RTX model',
  description: '',
  price: 20000,
  rating: 0,
  reviews: 0,
  stores: 2,
  imageUrl: 'https://images.example.test/new-gpu.jpg',
);

const _newCooler = Product(
  id: '21',
  backendId: 21,
  name: 'New CPU cooler',
  brand: 'Brand',
  category: ProductCategory.cooler,
  tagline: 'Air cooler',
  description: '',
  price: 2500,
  rating: 0,
  reviews: 0,
  stores: 1,
);

const _sameSpecGpu = Product(
  id: '22',
  backendId: 22,
  name: 'Same-spec graphics card',
  brand: 'Brand',
  category: ProductCategory.gpu,
  tagline: 'RTX model',
  description: '',
  price: 20000,
  rating: 0,
  reviews: 0,
  stores: 1,
  specs: {'vram': '8GB', 'memory_type': 'GDDR6'},
  offers: [
    MerchantOffer(
      merchant: 'Sigma Computer',
      merchantKey: 'sigma',
      price: 20000,
      inStock: true,
      lastSeen: 'today',
    ),
  ],
);

const _oldGpu = BuildPart(
  id: '10',
  slot: ComponentSlot.gpu,
  name: 'Current graphics card',
  brand: 'Brand',
  specLine: '',
  price: 10000,
  stores: 1,
  powerDraw: 150,
  specs: {'vram': '8GB', 'memory_type': 'GDDR6'},
);

class _BuilderRepository implements BuilderRepository {
  @override
  Future<PcBuild> getInitialBuild() async => const PcBuild(
    parts: {},
    warnings: [],
    compatibility: 100,
    estimatedWatts: 0,
    psuWatts: 0,
  );

  @override
  Future<Map<ComponentSlot, List<BuildPart>>> getOptions() async => {
    ComponentSlot.gpu: [_oldGpu],
  };
}

class _SavedBuildRepository extends SavedBuildRepository {
  _SavedBuildRepository(this.items) : super(tokenProvider: _noToken);

  static Future<String?> _noToken() async => null;

  List<SavedRecommendation> items;
  SavedRecommendation? updatedItem;

  @override
  Future<List<SavedRecommendation>> getAll() async => items;

  @override
  Future<SavedRecommendation> update(SavedRecommendation item) async {
    updatedItem = item;
    items = [item];
    return item;
  }
}

class _FlowHarness extends StatelessWidget {
  const _FlowHarness({required this.product, required this.repository});

  final Product product;
  final SavedBuildRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () =>
              showAddToBuildFlow(context, product, repository: repository),
          child: const Text('Open add flow'),
        ),
      ),
    );
  }
}

Future<BuilderBloc> _readyBuilderBloc() async {
  final repository = _BuilderRepository();
  final bloc = BuilderBloc(
    getInitialBuild: GetInitialBuild(repository),
    getBuildOptions: GetBuildOptions(repository),
  )..add(const BuilderStarted());
  await bloc.stream.firstWhere((state) => state.status == LoadStatus.success);
  return bloc;
}

Future<void> _pumpFlow(
  WidgetTester tester, {
  required BuilderBloc builderBloc,
  required _SavedBuildRepository repository,
  Product product = _newGpu,
}) async {
  await tester.pumpWidget(
    BlocProvider.value(
      value: builderBloc,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light,
        home: _FlowHarness(product: product, repository: repository),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('replaces a component in the selected saved build', (
    tester,
  ) async {
    final recommendation = SavedRecommendation(
      id: '42',
      name: 'Gaming build',
      kind: 'desktop',
      createdAt: DateTime.utc(2026, 12, 5),
      payload: {
        'product_ids': [10],
        'total_egp': 10000,
        'components': [
          {
            'slot': 'gpu',
            'product_id': 10,
            'name': _oldGpu.name,
            'brand': _oldGpu.brand,
            'price_egp': _oldGpu.price,
          },
        ],
      },
    );
    final repository = _SavedBuildRepository([recommendation]);
    final builderBloc = await _readyBuilderBloc();
    addTearDown(builderBloc.close);
    await _pumpFlow(tester, builderBloc: builderBloc, repository: repository);

    await tester.tap(find.text('Open add flow'));
    await tester.pumpAndSettle();
    expect(find.text('Gaming build'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('add-to-build-42')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();

    expect(repository.updatedItem?.payload['product_ids'], [20]);
    expect(builderBloc.state.build?.parts[ComponentSlot.gpu]?.id, '20');
    expect(
      builderBloc.state.build?.parts[ComponentSlot.gpu]?.imageUrl,
      'https://images.example.test/new-gpu.jpg',
    );
    expect(find.text('Build your PC'), findsOneWidget);
  });

  testWidgets('starts a new blank build with the chosen product', (
    tester,
  ) async {
    final repository = _SavedBuildRepository(const []);
    final builderBloc = await _readyBuilderBloc();
    addTearDown(builderBloc.close);
    await _pumpFlow(tester, builderBloc: builderBloc, repository: repository);

    await tester.tap(find.text('Open add flow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a new build'));
    await tester.pumpAndSettle();

    expect(builderBloc.state.build?.parts.keys.toList(), [ComponentSlot.gpu]);
    expect(builderBloc.state.build?.parts[ComponentSlot.gpu]?.id, '20');
    expect(find.text('Build your PC'), findsOneWidget);
  });

  testWidgets('adds a product when its slot is empty in a saved build', (
    tester,
  ) async {
    final recommendation = SavedRecommendation(
      id: '43',
      name: 'Build without a cooler',
      kind: 'desktop',
      createdAt: DateTime.utc(2026, 12, 5),
      payload: {
        'product_ids': [1, 2, 3, 4, 5, 6, 7],
        'total_egp': 50000,
        'components': [
          for (final entry in const [
            ('cpu', 1, 'CPU'),
            ('motherboard', 2, 'Motherboard'),
            ('ram', 3, 'RAM'),
            ('gpu', 4, 'GPU'),
            ('storage', 5, 'Storage'),
            ('case', 6, 'Case'),
            ('psu', 7, 'PSU'),
          ])
            {
              'slot': entry.$1,
              'product_id': entry.$2,
              'name': entry.$3,
              'brand': 'Brand',
              'price_egp': 5000,
            },
        ],
      },
    );
    final repository = _SavedBuildRepository([recommendation]);
    final builderBloc = await _readyBuilderBloc();
    addTearDown(builderBloc.close);
    await _pumpFlow(
      tester,
      builderBloc: builderBloc,
      repository: repository,
      product: _newCooler,
    );

    await tester.tap(find.text('Open add flow'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-to-build-43')));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(repository.updatedItem?.payload['product_ids'], [
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      21,
    ]);
    expect(builderBloc.state.build?.parts[ComponentSlot.cooler]?.id, '21');
  });

  testWidgets('hides same-spec builds from the same merchant and names them', (
    tester,
  ) async {
    SavedRecommendation build(String id, String name, String merchantKey) =>
        SavedRecommendation(
          id: id,
          name: name,
          kind: 'desktop',
          createdAt: DateTime.utc(2026, 12, 5),
          payload: {
            'product_ids': [10],
            'components': [
              {
                'slot': 'gpu',
                'product_id': 10,
                'name': _oldGpu.name,
                'brand': _oldGpu.brand,
                'price_egp': _oldGpu.price,
                'merchant_key': merchantKey,
              },
            ],
          },
        );

    final repository = _SavedBuildRepository([
      build('44', 'Same store build', 'sigma'),
      build('45', 'Different store build', '2b'),
    ]);
    final builderBloc = await _readyBuilderBloc();
    addTearDown(builderBloc.close);
    await _pumpFlow(
      tester,
      builderBloc: builderBloc,
      repository: repository,
      product: _sameSpecGpu,
    );

    await tester.tap(find.text('Open add flow'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Same store build'), findsOneWidget);
    expect(find.byKey(const ValueKey('add-to-build-44')), findsNothing);
    expect(find.byKey(const ValueKey('add-to-build-45')), findsOneWidget);
    expect(repository.updatedItem, isNull);
  });
}
