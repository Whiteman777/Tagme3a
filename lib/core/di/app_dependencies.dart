import '../../core/data/store_api_client.dart';
import '../../features/alerts/data/repositories/alerts_repository_impl.dart';
import '../../features/alerts/domain/repositories/alerts_repository.dart';
import '../../features/auth/data/repositories/fake_auth_repository.dart';
import '../../features/auth/data/repositories/unavailable_auth_repository.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/builder/data/datasources/builder_data_source.dart';
import '../../features/builder/data/repositories/builder_repository_impl.dart';
import '../../features/builder/domain/repositories/builder_repository.dart';
import '../../features/catalog/data/datasources/catalog_data_source.dart';
import '../../features/catalog/data/repositories/catalog_repository_impl.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/finder/data/repositories/finder_repository_impl.dart';
import '../../features/finder/data/services/finder_api_client.dart';
import '../../features/finder/domain/repositories/finder_repository.dart';
import '../../features/home/data/datasources/home_data_source.dart';
import '../../features/home/data/repositories/home_repository_impl.dart';
import '../../features/home/domain/repositories/home_repository.dart';
import '../../features/laptops/data/datasources/laptops_data_source.dart';
import '../../features/laptops/data/repositories/laptops_repository_impl.dart';
import '../../features/laptops/domain/repositories/laptops_repository.dart';
import '../../features/product/data/datasources/product_data_source.dart';
import '../../features/product/data/repositories/product_repository_impl.dart';
import '../../features/product/domain/repositories/product_repository.dart';
import '../../features/saved_builds/data/saved_build_repository.dart';
import '../storage/app_preferences.dart';

/// Composition root.
///
/// [AppDependencies.mock] is test-only and fully offline.
/// [AppDependencies.live] points catalog, product details, builder, laptops,
/// finder and alerts at FastAPI/Firebase-backed repositories.
class AppDependencies {
  const AppDependencies({
    required this.homeRepository,
    required this.catalogRepository,
    required this.productRepository,
    required this.builderRepository,
    required this.laptopsRepository,
    required this.alertsRepository,
    required this.finderRepository,
    required this.authRepository,
    required this.preferences,
    required this.savedBuildRepository,
  });

  final HomeRepository homeRepository;
  final CatalogRepository catalogRepository;
  final ProductRepository productRepository;
  final BuilderRepository builderRepository;
  final LaptopsRepository laptopsRepository;
  final AlertsRepository alertsRepository;
  final FinderRepository finderRepository;
  final AuthRepository authRepository;
  final AppPreferences preferences;
  final SavedBuildRepository savedBuildRepository;

  factory AppDependencies.mock({
    AuthRepository? authRepository,
    AppPreferences? preferences,
  }) {
    final laptopsRepository = LaptopsRepositoryImpl(LaptopsMockDataSource());
    final builderRepository = BuilderRepositoryImpl(BuilderMockDataSource());
    final savedBuildStorage = <String, String>{};
    final savedBuildRepository = SavedBuildRepository(
      tokenProvider: () async => null,
      readPreference: (key) async => savedBuildStorage[key],
      writePreference: (key, value) async => savedBuildStorage[key] = value,
    );

    return AppDependencies(
      homeRepository: HomeRepositoryImpl(HomeMockDataSource()),
      catalogRepository: CatalogRepositoryImpl(CatalogMockDataSource()),
      productRepository: ProductRepositoryImpl(ProductMockDataSource()),
      builderRepository: builderRepository,
      laptopsRepository: laptopsRepository,
      alertsRepository: AlertsRepositoryImpl(AlertsMockDataSource()),
      finderRepository: FinderRepositoryImpl(
        laptopsRepository: laptopsRepository,
        builderRepository: builderRepository,
      ),
      authRepository: authRepository ?? FakeAuthRepository(),
      preferences:
          preferences ??
          InMemoryAppPreferences(onboardingComplete: true, guest: true),
      savedBuildRepository: savedBuildRepository,
    );
  }

  /// Talks to the FastAPI backend for live catalog and recommendation data.
  factory AppDependencies.live({
    StoreApiClient? apiClient,
    AuthRepository? authRepository,
    AppPreferences? preferences,
  }) {
    final client = apiClient ?? StoreApiClient();
    final laptopsRepository = LaptopsRepositoryImpl(
      LaptopsApiDataSource(client),
    );
    final builderRepository = BuilderRepositoryImpl(
      BuilderApiDataSource(client),
    );

    return AppDependencies(
      homeRepository: HomeRepositoryImpl(HomeApiDataSource(client)),
      catalogRepository: CatalogRepositoryImpl(CatalogApiDataSource(client)),
      productRepository: ProductRepositoryImpl(ProductApiDataSource(client)),
      builderRepository: builderRepository,
      laptopsRepository: laptopsRepository,
      alertsRepository: AlertsRepositoryImpl(AlertsApiDataSource()),
      finderRepository: FinderRepositoryImpl(
        apiClient: FinderApiClient(),
        laptopsRepository: laptopsRepository,
        builderRepository: builderRepository,
      ),
      authRepository: authRepository ?? const UnavailableAuthRepository(),
      preferences: preferences ?? SharedPreferencesAppPreferences(),
      savedBuildRepository: SavedBuildRepository(),
    );
  }
}
