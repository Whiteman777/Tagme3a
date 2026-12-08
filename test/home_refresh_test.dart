import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/home_feed.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/core/presentation/load_status.dart';
import 'package:tagme3a/core/storage/app_preferences.dart';
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/auth/data/repositories/fake_auth_repository.dart';
import 'package:tagme3a/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:tagme3a/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:tagme3a/features/favorites/presentation/bloc/favorites_cubit.dart';
import 'package:tagme3a/features/home/domain/repositories/home_repository.dart';
import 'package:tagme3a/features/home/domain/usecases/get_home_feed.dart';
import 'package:tagme3a/features/home/presentation/bloc/home_bloc.dart';
import 'package:tagme3a/features/home/presentation/bloc/home_event.dart';
import 'package:tagme3a/features/home/presentation/pages/home_page.dart';
import 'package:tagme3a/features/navigation/presentation/cubit/navigation_cubit.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

Product _product(String id, ProductCategory category) => Product(
  id: id,
  name: 'Test $id',
  brand: 'Brand',
  category: category,
  tagline: 'Test product',
  description: 'Test description',
  price: 1,
  rating: 4.5,
  reviews: 1,
  stores: 1,
);

class _HomeRepository implements HomeRepository {
  int fetchCount = 0;
  Completer<void>? pauseNextFetch;
  bool failNextFetch = false;

  @override
  Future<HomeFeed> getHomeFeed() async {
    final request = ++fetchCount;
    final pause = pauseNextFetch;
    pauseNextFetch = null;
    if (pause != null) await pause.future;
    if (failNextFetch) {
      failNextFetch = false;
      throw StateError('home feed unavailable');
    }
    return HomeFeed(
      deals: List.generate(
        8,
        (index) => _product('deal-$request-$index', ProductCategory.gpu),
      ),
      laptops: List.generate(
        5,
        (index) => _product('laptop-$request-$index', ProductCategory.laptop),
      ),
      trending: const [],
      updatedAt: 'request-$request',
      trackedOffers: request,
      verifiedStores: 1,
    );
  }
}

class _CatalogRepository implements CatalogRepository {
  @override
  Future<List<Product>> getProducts() async => const [];
}

void main() {
  testWidgets('home refresh button reloads and shows a loading indicator', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _HomeRepository();
    final homeBloc = HomeBloc(getHomeFeed: GetHomeFeed(repository));
    final initialLoad = homeBloc.stream.firstWhere(
      (state) => state.status == LoadStatus.success,
    );
    homeBloc.add(const HomeStarted());
    await initialLoad;

    final pause = Completer<void>();
    repository.pauseNextFetch = pause;
    final navigationCubit = NavigationCubit();
    final authRepository = FakeAuthRepository();
    final authBloc = AuthBloc(authRepository);
    final favoritesCubit = FavoritesCubit(
      catalogRepository: _CatalogRepository(),
      preferences: InMemoryAppPreferences(),
    );
    addTearDown(homeBloc.close);
    addTearDown(navigationCubit.close);
    addTearDown(authBloc.close);
    addTearDown(authRepository.dispose);
    addTearDown(favoritesCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: homeBloc),
          BlocProvider.value(value: navigationCubit),
          BlocProvider.value(value: authBloc),
          BlocProvider.value(value: favoritesCubit),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(0.9)),
            child: child!,
          ),
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HomePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final feedList = find.byKey(const ValueKey('home-feed-scroll'));
    final categoryList = find.byKey(const ValueKey('home-categories-scroll'));
    final dealsList = find.byKey(const ValueKey('home-deals-scroll'));
    final laptopsList = find.byKey(const ValueKey('home-laptops-scroll'));

    await tester.drag(categoryList, const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListView>(categoryList).controller!.offset,
      greaterThan(0),
    );
    await tester.drag(feedList, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.drag(dealsList, const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListView>(dealsList).controller!.offset,
      greaterThan(0),
    );
    await tester.drag(feedList, const Offset(0, -650));
    await tester.pumpAndSettle();
    await tester.drag(laptopsList, const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(
      tester.widget<ListView>(laptopsList).controller!.offset,
      greaterThan(0),
    );
    expect(
      tester.widget<ListView>(feedList).controller!.offset,
      greaterThan(0),
    );

    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(repository.fetchCount, 2);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<ListView>(feedList).controller!.offset, 0);
    expect(tester.widget<ListView>(categoryList).controller!.offset, 0);

    pause.complete();
    await tester.pumpAndSettle();

    expect(homeBloc.state.feed?.updatedAt, 'request-2');
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.drag(feedList, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(tester.widget<ListView>(dealsList).controller!.offset, 0);
    await tester.drag(feedList, const Offset(0, -650));
    await tester.pumpAndSettle();
    expect(tester.widget<ListView>(laptopsList).controller!.offset, 0);
  });

  test('refresh waits for fresh data before completing', () async {
    final repository = _HomeRepository();
    final bloc = HomeBloc(getHomeFeed: GetHomeFeed(repository));
    addTearDown(bloc.close);

    final initialLoad = bloc.stream.firstWhere(
      (state) => state.status == LoadStatus.success,
    );
    bloc.add(const HomeStarted());
    await initialLoad;

    final pause = Completer<void>();
    repository.pauseNextFetch = pause;
    final refresh = bloc.refresh();
    final refreshingState = bloc.stream.firstWhere(
      (state) => state.isRefreshing,
    );
    await refreshingState;

    expect(repository.fetchCount, 2);
    expect(bloc.state.isRefreshing, isTrue);
    pause.complete();
    await refresh;

    expect(bloc.state.isRefreshing, isFalse);
    expect(bloc.state.feed?.updatedAt, 'request-2');
  });

  test('refresh failure keeps the feed and exposes an error state', () async {
    final repository = _HomeRepository();
    final bloc = HomeBloc(getHomeFeed: GetHomeFeed(repository));
    addTearDown(bloc.close);

    final initialLoad = bloc.stream.firstWhere(
      (state) => state.status == LoadStatus.success,
    );
    bloc.add(const HomeStarted());
    await initialLoad;
    repository.failNextFetch = true;

    await bloc.refresh();

    expect(bloc.state.feed?.updatedAt, 'request-1');
    expect(bloc.state.isRefreshing, isFalse);
    expect(bloc.state.errorMessage, 'homeLoadFailed');
  });
}
