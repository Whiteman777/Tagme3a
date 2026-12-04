import '../../features/alerts/data/repositories/alerts_repository_impl.dart';
import '../../features/alerts/domain/repositories/alerts_repository.dart';
import '../../features/builder/data/repositories/builder_repository_impl.dart';
import '../../features/builder/domain/repositories/builder_repository.dart';
import '../../features/catalog/data/repositories/catalog_repository_impl.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/finder/data/repositories/finder_repository_impl.dart';
import '../../features/finder/domain/repositories/finder_repository.dart';
import '../../features/home/data/repositories/home_repository_impl.dart';
import '../../features/home/domain/repositories/home_repository.dart';
import '../../features/laptops/data/repositories/laptops_repository_impl.dart';
import '../../features/laptops/domain/repositories/laptops_repository.dart';
import '../../features/product/data/repositories/product_repository_impl.dart';
import '../../features/product/domain/repositories/product_repository.dart';

/// Composition root. Everything here points at mock data sources, so the demo
/// boots with no backend, network or credentials. The finder repository is the
/// exception: it calls the FastAPI recommender and falls back to these same
/// mock sources when the backend is unreachable.
class AppDependencies {
  const AppDependencies({
    required this.homeRepository,
    required this.catalogRepository,
    required this.productRepository,
    required this.builderRepository,
    required this.laptopsRepository,
    required this.alertsRepository,
    required this.finderRepository,
  });

  final HomeRepository homeRepository;
  final CatalogRepository catalogRepository;
  final ProductRepository productRepository;
  final BuilderRepository builderRepository;
  final LaptopsRepository laptopsRepository;
  final AlertsRepository alertsRepository;
  final FinderRepository finderRepository;

  factory AppDependencies.mock() {
    final laptopsRepository = LaptopsRepositoryImpl(LaptopsMockDataSource());
    final builderRepository = BuilderRepositoryImpl(BuilderMockDataSource());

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
    );
  }
}
