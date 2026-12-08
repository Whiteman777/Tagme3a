import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/price_alert.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/core/presentation/widgets/product_artwork.dart';
import 'package:tagme3a/core/storage/app_preferences.dart';
import 'package:tagme3a/core/theme/app_colors.dart';
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/alerts/domain/repositories/alerts_repository.dart';
import 'package:tagme3a/features/alerts/domain/usecases/get_price_alerts.dart';
import 'package:tagme3a/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:tagme3a/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:tagme3a/features/compare/presentation/bloc/compare_bloc.dart';
import 'package:tagme3a/features/favorites/presentation/bloc/favorites_cubit.dart';
import 'package:tagme3a/features/product/domain/repositories/product_repository.dart';
import 'package:tagme3a/features/product/presentation/pages/product_details_screen.dart';
import 'package:tagme3a/features/saved_builds/data/saved_build_repository.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

class _ProductRepository implements ProductRepository {
  _ProductRepository(this.product);

  final Product product;

  @override
  Future<Product> getProductById(String id) async => product;
}

class _AlertsRepository implements AlertsRepository {
  @override
  Future<List<PriceAlert>> getAlerts() async => [];

  @override
  Future<PriceAlert> createAlert(Product product) async =>
      throw UnimplementedError();

  @override
  Future<void> setActive(String id, bool active) async {}

  @override
  Future<void> deleteAlert(String id) async {}

  @override
  Future<void> registerDeviceToken(String token, String platform) async {}
}

class _CatalogRepository implements CatalogRepository {
  _CatalogRepository(this.products);

  final List<Product> products;

  @override
  Future<List<Product>> getProducts() async => products;
}

void main() {
  testWidgets(
    'product details saves a laptop beside compare and alert actions',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const product = Product(
        id: 'laptop-12',
        backendId: 12,
        name: 'Test Laptop',
        brand: 'Example',
        category: ProductCategory.laptop,
        tagline: '8GB RAM, 512GB SSD',
        description: 'Laptop description',
        price: 35000,
        rating: 4.5,
        reviews: 1,
        stores: 2,
        specs: {'ram': '8GB', 'storage': '512GB SSD'},
      );
      final preferences = <String, String>{};
      final savedBuildRepository = SavedBuildRepository(
        tokenProvider: () async => null,
        readPreference: (key) async => preferences[key],
        writePreference: (key, value) async => preferences[key] = value,
      );
      final alertsRepository = _AlertsRepository();
      final alertsBloc = AlertsBloc(
        getPriceAlerts: GetPriceAlerts(alertsRepository),
        repository: alertsRepository,
      );
      final compareBloc = CompareBloc();
      final favoritesCubit = FavoritesCubit(
        catalogRepository: _CatalogRepository([product]),
        preferences: InMemoryAppPreferences(),
      );
      addTearDown(alertsBloc.close);
      addTearDown(compareBloc.close);
      addTearDown(favoritesCubit.close);

      await tester.pumpWidget(
        RepositoryProvider<ProductRepository>(
          create: (_) => _ProductRepository(product),
          child: MultiBlocProvider(
            providers: [
              BlocProvider<AlertsBloc>.value(value: alertsBloc),
              BlocProvider<CompareBloc>.value(value: compareBloc),
              BlocProvider<FavoritesCubit>.value(value: favoritesCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ProductDetailsScreen(
                product: product,
                savedBuildRepository: savedBuildRepository,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byType(ProductArtwork)).height,
        greaterThan(245),
      );
      expect(find.byTooltip('Add to My Builds'), findsOneWidget);
      expect(find.text('Add laptop to comparison'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pumpAndSettle();
      expect(favoritesCubit.state.contains(product.id), isTrue);
      await tester.tap(find.byTooltip('Remove from favorites'));
      await tester.pumpAndSettle();
      expect(favoritesCubit.state.contains(product.id), isFalse);
      final saveButton = find.byKey(const ValueKey('save-laptop-to-build'));
      expect(tester.widget<Material>(saveButton).color, AppColors.softBlue);

      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Saved "Test Laptop" to My builds'), findsOneWidget);
      expect(tester.widget<Material>(saveButton).color, AppColors.successSoft);
      final saved = await savedBuildRepository.getAll();
      expect(saved, hasLength(1));
      expect(saved.single.kind, 'laptop');
      expect(saved.single.payload['laptop_id'], '12');
      expect(saved.single.payload['price_egp'], 35000);

      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(await savedBuildRepository.getAll(), hasLength(1));
    },
  );
}
