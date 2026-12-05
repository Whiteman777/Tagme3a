import '../../features/alerts/data/repositories/alerts_repository_impl.dart';
import '../../features/alerts/domain/repositories/alerts_repository.dart';
import '../../features/builder/data/repositories/builder_repository_impl.dart';
import '../../features/builder/domain/repositories/builder_repository.dart';
import '../../features/catalog/data/repositories/catalog_repository_impl.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/home/data/repositories/home_repository_impl.dart';
import '../../features/home/domain/repositories/home_repository.dart';
import '../../features/laptops/data/repositories/laptops_repository_impl.dart';
import '../../features/laptops/domain/repositories/laptops_repository.dart';
import '../../features/product/data/repositories/product_repository_impl.dart';
import '../../features/product/domain/repositories/product_repository.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';

/// Composition root. Everything here points at mock data sources, so the demo
/// boots with no backend, network or credentials.
class AppDependencies {
  const AppDependencies({
    required this.homeRepository,
    required this.catalogRepository,
    required this.productRepository,
    required this.builderRepository,
    required this.laptopsRepository,
    required this.alertsRepository,
    required this.profileRepository,
  });

  final HomeRepository homeRepository;
  final CatalogRepository catalogRepository;
  final ProductRepository productRepository;
  final BuilderRepository builderRepository;
  final LaptopsRepository laptopsRepository;
  final AlertsRepository alertsRepository;
  final ProfileRepository profileRepository;

  factory AppDependencies.mock() {
    return AppDependencies(
      homeRepository: HomeRepositoryImpl(HomeMockDataSource()),
      catalogRepository: CatalogRepositoryImpl(CatalogMockDataSource()),
      productRepository: ProductRepositoryImpl(ProductMockDataSource()),
      builderRepository: BuilderRepositoryImpl(BuilderMockDataSource()),
      laptopsRepository: LaptopsRepositoryImpl(LaptopsMockDataSource()),
      alertsRepository: AlertsRepositoryImpl(AlertsMockDataSource()),
      profileRepository: ProfileRepositoryImpl(ProfileMockDataSource()),
    );
  }
}
