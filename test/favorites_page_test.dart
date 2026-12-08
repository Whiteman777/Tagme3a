import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/core/storage/app_preferences.dart';
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:tagme3a/features/favorites/presentation/bloc/favorites_cubit.dart';
import 'package:tagme3a/features/favorites/presentation/pages/favorites_page.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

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
  testWidgets('lists saved products and removes them from favorites', (
    tester,
  ) async {
    final preferences = InMemoryAppPreferences();
    await preferences.setFavoriteProductIds(null, [_product.id]);
    final cubit = FavoritesCubit(
      catalogRepository: _CatalogRepository([_product]),
      preferences: preferences,
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const FavoritesPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test GPU'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove from favorites'));
    await tester.pumpAndSettle();

    expect(find.text('Test GPU'), findsNothing);
    expect(find.text('No saved products yet'), findsOneWidget);
  });
}
