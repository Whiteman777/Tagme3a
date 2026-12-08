import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/core/storage/app_preferences.dart';
import 'package:tagme3a/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:tagme3a/features/favorites/presentation/bloc/favorites_cubit.dart';

class _CatalogRepository implements CatalogRepository {
  _CatalogRepository(this.products);

  final List<Product> products;

  @override
  Future<List<Product>> getProducts() async => products;
}

const _product = Product(
  id: 'gpu-1',
  name: 'Test GPU',
  brand: 'Example',
  category: ProductCategory.gpu,
  tagline: 'Test product',
  description: 'Test description',
  price: 1000,
  rating: 4.5,
  reviews: 1,
  stores: 1,
);

void main() {
  test('loads and toggles favorites in local preferences', () async {
    final preferences = InMemoryAppPreferences();
    await preferences.setFavoriteProductIds(null, [_product.id]);
    final cubit = FavoritesCubit(
      catalogRepository: _CatalogRepository([_product]),
      preferences: preferences,
    );
    addTearDown(cubit.close);

    await cubit.stream.firstWhere((state) => !state.isLoading);
    expect(cubit.state.contains(_product.id), isTrue);

    await cubit.toggle(_product);

    expect(cubit.state.contains(_product.id), isFalse);
    expect(await preferences.getFavoriteProductIds(null), isEmpty);
  });

  test('moves guest favorites to the signed-in account', () async {
    final preferences = InMemoryAppPreferences();
    await preferences.setFavoriteProductIds(null, [_product.id]);
    final cubit = FavoritesCubit(
      catalogRepository: _CatalogRepository([_product]),
      preferences: preferences,
    );
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => !state.isLoading);

    final accountLoad = cubit.stream.firstWhere(
      (state) => !state.isLoading && state.contains(_product.id),
    );
    cubit.selectAccount('user-1');
    await accountLoad;

    expect(await preferences.getFavoriteProductIds('user-1'), [_product.id]);
    expect(await preferences.getFavoriteProductIds(null), isEmpty);
  });

  test('loads product details for the favorites list', () async {
    final preferences = InMemoryAppPreferences();
    await preferences.setFavoriteProductIds(null, [_product.id]);
    final cubit = FavoritesCubit(
      catalogRepository: _CatalogRepository([_product]),
      preferences: preferences,
    );
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => !state.isLoading);

    await cubit.loadProducts();

    expect(cubit.state.favoriteProducts, [_product]);
  });
}
