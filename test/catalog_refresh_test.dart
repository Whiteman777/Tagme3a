import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/core/presentation/load_status.dart';
import 'package:tagme3a/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:tagme3a/features/catalog/domain/usecases/get_catalog_products.dart';
import 'package:tagme3a/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:tagme3a/features/catalog/presentation/bloc/catalog_event.dart';

Product _product(String id) => Product(
  id: id,
  name: id,
  brand: 'Brand',
  category: ProductCategory.cpu,
  tagline: 'Test',
  description: 'Test',
  price: 100,
  rating: 0,
  reviews: 0,
  stores: 1,
);

class _CatalogRepository implements CatalogRepository {
  int fetchCount = 0;
  Completer<void>? pauseNextFetch;
  Completer<void>? nextFetchStarted;
  bool failNextFetch = false;

  @override
  Future<List<Product>> getProducts() async {
    final request = ++fetchCount;
    nextFetchStarted?.complete();
    nextFetchStarted = null;
    final pause = pauseNextFetch;
    pauseNextFetch = null;
    if (pause != null) await pause.future;
    if (failNextFetch) {
      failNextFetch = false;
      throw StateError('catalog unavailable');
    }
    return [_product('product-$request')];
  }
}

void main() {
  test('catalog refresh retains content until new data arrives', () async {
    final repository = _CatalogRepository();
    final bloc = CatalogBloc(
      getCatalogProducts: GetCatalogProducts(repository),
    );
    addTearDown(bloc.close);

    final initialLoad = bloc.stream.firstWhere(
      (state) => state.status == LoadStatus.success,
    );
    bloc.add(const CatalogStarted());
    await initialLoad;

    final pause = Completer<void>();
    final started = Completer<void>();
    repository.pauseNextFetch = pause;
    repository.nextFetchStarted = started;
    final refresh = bloc.refresh();
    await started.future;

    expect(bloc.state.status, LoadStatus.success);
    expect(bloc.state.visibleProducts.single.id, 'product-1');

    pause.complete();
    await refresh;
    expect(bloc.state.visibleProducts.single.id, 'product-2');

    repository.failNextFetch = true;
    await bloc.refresh();
    expect(bloc.state.status, LoadStatus.success);
    expect(bloc.state.visibleProducts.single.id, 'product-2');
    expect(bloc.state.errorMessage, 'catalogLoadFailed');
  });
}
