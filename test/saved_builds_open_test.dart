import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/laptop.dart';
import 'package:tagme3a/core/domain/entities/pc_build.dart';
import 'package:tagme3a/core/constants/app_assets.dart';
import 'package:tagme3a/core/theme/app_colors.dart';
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/auth/data/repositories/fake_auth_repository.dart';
import 'package:tagme3a/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:tagme3a/features/builder/domain/repositories/builder_repository.dart';
import 'package:tagme3a/features/builder/domain/usecases/get_builder_data.dart';
import 'package:tagme3a/features/builder/presentation/bloc/builder_bloc.dart';
import 'package:tagme3a/features/laptops/domain/repositories/laptops_repository.dart';
import 'package:tagme3a/features/laptops/domain/usecases/get_laptops.dart';
import 'package:tagme3a/features/laptops/presentation/bloc/laptops_bloc.dart';
import 'package:tagme3a/features/laptops/presentation/bloc/laptops_event.dart';
import 'package:tagme3a/features/laptops/presentation/widgets/laptop_artwork.dart';
import 'package:tagme3a/features/navigation/presentation/pages/app_shell.dart';
import 'package:tagme3a/features/navigation/presentation/cubit/navigation_cubit.dart';
import 'package:tagme3a/features/saved_builds/data/saved_build_repository.dart';
import 'package:tagme3a/features/saved_builds/domain/saved_build.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

const _savedRecommendationsKey = 'tagme3a.saved_recommendations.v1';

class _StubBuilderRepository implements BuilderRepository {
  @override
  Future<PcBuild> getInitialBuild() async => const PcBuild(
    parts: {},
    warnings: [],
    compatibility: 100,
    estimatedWatts: 0,
    psuWatts: 0,
  );

  @override
  Future<Map<ComponentSlot, List<BuildPart>>> getOptions() async => const {};
}

class _StubLaptopsRepository implements LaptopsRepository {
  _StubLaptopsRepository([this.laptops = const []]);

  final List<Laptop> laptops;

  @override
  Future<List<Laptop>> getLaptops() async => laptops;
}

SavedBuildRepository _repository(Map<String, Object?> savedPayload) {
  final storage = {
    _savedRecommendationsKey: jsonEncode([
      {
        'id': savedPayload['id'],
        'name': savedPayload['name'],
        'kind': savedPayload['kind'],
        'created_at': DateTime(2026).toIso8601String(),
        'payload': savedPayload['payload'],
      },
    ]),
  };
  return SavedBuildRepository(
    tokenProvider: () async => null,
    readPreference: (key) async => storage[key],
    writePreference: (key, value) async => storage[key] = value,
  );
}

Future<void> _pumpSavedBuilds(
  WidgetTester tester,
  SavedBuildRepository repository, {
  List<Laptop> laptops = const [],
}) async {
  await tester.binding.setSurfaceSize(const Size(430, 932));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final builderRepository = _StubBuilderRepository();
  final builderBloc = BuilderBloc(
    getInitialBuild: GetInitialBuild(builderRepository),
    getBuildOptions: GetBuildOptions(builderRepository),
  );
  final laptopsBloc = LaptopsBloc(
    getLaptops: GetLaptops(_StubLaptopsRepository(laptops)),
  );
  if (laptops.isNotEmpty) {
    laptopsBloc.add(const LaptopsStarted());
    await laptopsBloc.stream.firstWhere((state) => state.allLaptops.isNotEmpty);
  }
  final authRepository = FakeAuthRepository();
  final authBloc = AuthBloc(authRepository);
  final navigationCubit = NavigationCubit();
  addTearDown(builderBloc.close);
  addTearDown(laptopsBloc.close);
  addTearDown(authBloc.close);
  addTearDown(authRepository.dispose);
  addTearDown(navigationCubit.close);

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: builderBloc),
        BlocProvider.value(value: laptopsBloc),
        BlocProvider.value(value: authBloc),
        BlocProvider.value(value: navigationCubit),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light,
        home: SavedBuildsPage(repository: repository),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pull-to-refresh reloads newly saved laptops', (tester) async {
    final storage = <String, String>{};
    final repository = SavedBuildRepository(
      tokenProvider: () async => null,
      readPreference: (key) async => storage[key],
      writePreference: (key, value) async => storage[key] = value,
    );
    await _pumpSavedBuilds(tester, repository);

    expect(find.text('Newly saved laptop'), findsNothing);
    await repository.save(
      SavedRecommendation(
        id: 'laptop-new',
        name: 'Newly saved laptop',
        kind: 'laptop',
        createdAt: DateTime(2026),
        payload: {'laptop_id': '12', 'price_egp': 35000},
      ),
    );

    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();

    expect(find.text('Newly saved laptop'), findsOneWidget);
  });

  testWidgets('opens a saved desktop build in the builder', (tester) async {
    final repository = _repository({
      'id': 'desktop-test',
      'name': 'Saved gaming build',
      'kind': 'desktop',
      'payload': {
        'compatible': true,
        'product_ids': [12],
        'components': [
          {
            'slot': 'cpu',
            'product_id': 12,
            'name': 'Saved Ryzen 5 7600',
            'brand': 'AMD',
            'model': 'AM5',
            'price_egp': 9000,
          },
        ],
      },
    });
    await _pumpSavedBuilds(tester, repository);

    await tester.tap(find.text('Saved gaming build'));
    await tester.pumpAndSettle();

    expect(find.text('Build your PC'), findsOneWidget);
    expect(find.text('Saved Ryzen 5 7600'), findsOneWidget);
    final exception = tester.takeException();
    expect(exception, isNull);
  });

  testWidgets('uses catalog laptop artwork when a saved photo is missing', (
    tester,
  ) async {
    const laptop = Laptop(
      id: 'catalog-id',
      name: 'Lenovo LOQ 15IRX9',
      brand: 'Lenovo',
      imageAsset: AppAssets.laptop,
      imageUrl: 'https://images.example.test/loq.jpg',
      price: 55999,
      processor: 'Intel Core i7',
      gpu: 'RTX 4060',
      ram: '16 GB',
      storage: '1 TB SSD',
      display: '15.6 inch',
      rating: 0,
      stores: 1,
      inStock: true,
      useCases: [LaptopUseCase.gaming],
      useCaseScores: {LaptopUseCase.gaming: 90},
    );
    final repository = _repository({
      'id': 'laptop-legacy',
      'name': 'My saved laptop',
      'kind': 'laptop',
      'payload': {
        'laptop_id': 'old-id',
        'model_name': 'Lenovo LOQ 15IRX9',
        'price_egp': 55999,
      },
    });
    await _pumpSavedBuilds(tester, repository, laptops: const [laptop]);

    final artwork = tester.widget<LaptopArtwork>(find.byType(LaptopArtwork));
    expect(artwork.laptop.imageUrl, 'https://images.example.test/loq.jpg');
  });

  testWidgets('opens saved laptop details when the live model is unavailable', (
    tester,
  ) async {
    final repository = _repository({
      'id': 'laptop-test',
      'name': 'Saved laptop',
      'kind': 'laptop',
      'payload': {
        'laptop_id': 'not-in-current-catalog',
        'brand': 'Lenovo',
        'model_name': 'Saved laptop',
        'price_egp': 45000,
        'specs': ['RTX 4060', '16GB RAM'],
        'reasons': ['Good gaming performance'],
      },
    });
    await _pumpSavedBuilds(tester, repository);

    await tester.tap(find.text('Saved laptop').first);
    await tester.pumpAndSettle();

    expect(find.text('RTX 4060'), findsOneWidget);
    expect(find.text('16GB RAM'), findsOneWidget);
    expect(find.text('Good gaming performance'), findsOneWidget);
    final bottomSheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(bottomSheet.backgroundColor, AppColors.surface);
    expect(tester.takeException(), isNull);
  });
}
