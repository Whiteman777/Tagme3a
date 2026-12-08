import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/core/presentation/load_status.dart';
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:tagme3a/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:tagme3a/features/catalog/presentation/bloc/catalog_event.dart';
import 'package:tagme3a/features/catalog/domain/usecases/get_catalog_products.dart';
import 'package:tagme3a/features/catalog/presentation/pages/catalog_page.dart';
import 'package:tagme3a/features/navigation/presentation/cubit/navigation_cubit.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

class _CatalogRepository implements CatalogRepository {
  int fetchCount = 0;

  @override
  Future<List<Product>> getProducts() async {
    fetchCount++;
    return List.generate(
      24,
      (index) => Product(
        id: 'product-$index',
        name: 'Test product $index',
        brand: 'Brand',
        category: ProductCategory.gpu,
        tagline: 'Test product',
        description: 'Test description',
        price: 10000 + index,
        rating: 4.5,
        reviews: 1,
        stores: 1,
      ),
    );
  }
}

void main() {
  test(
    'selecting the active tab emits a reselect without changing tabs',
    () async {
      final navigationCubit = NavigationCubit();
      addTearDown(navigationCubit.close);
      final reselected = navigationCubit.reselectedTabs.first;

      navigationCubit.select(NavigationCubit.homeTab);

      expect(await reselected, NavigationCubit.homeTab);
      expect(navigationCubit.state, NavigationCubit.homeTab);
    },
  );

  testWidgets('reselecting Store scrolls to top and fetches fresh products', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _CatalogRepository();
    final catalogBloc = CatalogBloc(
      getCatalogProducts: GetCatalogProducts(repository),
    );
    final navigationCubit = NavigationCubit();
    addTearDown(catalogBloc.close);
    addTearDown(navigationCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: catalogBloc),
          BlocProvider.value(value: navigationCubit),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const CatalogPage(),
        ),
      ),
    );

    catalogBloc.add(const CatalogStarted());
    await tester.pumpAndSettle();
    expect(repository.fetchCount, 1);
    expect(catalogBloc.state.status, LoadStatus.success);

    await tester.drag(find.byType(GridView), const Offset(0, -900));
    await tester.pumpAndSettle();
    final grid = tester.widget<GridView>(find.byType(GridView));
    expect(grid.controller!.offset, greaterThan(0));

    navigationCubit.select(NavigationCubit.storeTab);
    navigationCubit.select(NavigationCubit.storeTab);
    await tester.pumpAndSettle();

    expect(repository.fetchCount, 2);
    expect(catalogBloc.state.status, LoadStatus.success);
    expect(
      tester.widget<GridView>(find.byType(GridView)).controller!.offset,
      0,
    );
    expect(tester.takeException(), isNull);
  });
}
