import '../../../../core/data/mock_catalog_data.dart';
import '../../../../core/data/store_api_client.dart';
import '../../../../core/domain/entities/home_feed.dart';

abstract class HomeDataSource {
  Future<HomeFeed> fetchFeed();
}

/// Bundled demo feed used offline and as a fallback when the backend is
/// unreachable.
class HomeMockDataSource implements HomeDataSource {
  @override
  Future<HomeFeed> fetchFeed() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final deals = MockCatalogData.deals.take(4).toList(growable: false);
    final laptops = MockCatalogData.laptops.take(3).toList(growable: false);
    final trending = MockCatalogData.products
        .where((product) => !product.category.isLaptop && product.stores >= 4)
        .take(4)
        .toList(growable: false);
    return HomeFeed(
      deals: deals,
      laptops: laptops,
      trending: trending,
      updatedAt: 'منذ 12 دقيقة',
      trackedOffers: 12480,
      verifiedStores: 6,
    );
  }
}

/// Home feed derived from the live catalog: strongest spreads become deals,
/// the best-covered non-laptops become trending, and the trust strip reflects
/// real tracked offers and active merchants.
class HomeApiDataSource implements HomeDataSource {
  const HomeApiDataSource(this._client);

  final StoreApiClient _client;

  @override
  Future<HomeFeed> fetchFeed() async {
    final productsFuture = _client.fetchProducts();
    final merchantsFuture = _client.fetchMerchantCount();
    final products = await productsFuture;
    final merchants = await merchantsFuture;

    final inStock = products.where((product) => product.inStock).toList();
    final laptops = inStock.where((product) => product.isLaptop).toList()
      ..sort((a, b) => b.stores.compareTo(a.stores));
    final desktops = inStock.where((product) => !product.isLaptop).toList();

    final spreadDeals =
        desktops.where((product) => (product.priceSpread ?? 0) > 0).toList()
          ..sort((a, b) => (b.priceSpread ?? 0).compareTo(a.priceSpread ?? 0));

    final trending = [...desktops]
      ..sort((a, b) {
        final coverage = b.stores.compareTo(a.stores);
        return coverage != 0 ? coverage : a.price.compareTo(b.price);
      });

    final dealIds = spreadDeals.map((product) => product.id).toSet();
    final deals = [
      ...spreadDeals,
      ...trending.where((product) => !dealIds.contains(product.id)),
    ].take(4).toList(growable: false);

    return HomeFeed(
      deals: deals,
      laptops: laptops.take(3).toList(growable: false),
      trending: trending.take(4).toList(growable: false),
      updatedAt: 'الآن',
      trackedOffers: products.fold<int>(
        0,
        (sum, product) => sum + product.stores,
      ),
      verifiedStores: merchants,
    );
  }
}
