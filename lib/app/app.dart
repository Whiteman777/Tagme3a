import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/di/app_dependencies.dart';
import '../core/presentation/app_scroll_behavior.dart';
import '../core/theme/app_theme.dart';
import '../features/alerts/domain/repositories/alerts_repository.dart';
import '../features/alerts/domain/usecases/get_price_alerts.dart';
import '../features/alerts/presentation/bloc/alerts_bloc.dart';
import '../features/alerts/presentation/bloc/alerts_event.dart';
import '../features/auth/data/repositories/firebase_auth_repository.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/bloc/auth_event.dart';
import '../features/auth/presentation/bloc/auth_state.dart';
import '../features/favorites/presentation/bloc/favorites_cubit.dart';
import '../features/builder/domain/repositories/builder_repository.dart';
import '../features/builder/domain/usecases/get_builder_data.dart';
import '../features/builder/presentation/bloc/builder_bloc.dart';
import '../features/builder/presentation/bloc/builder_event.dart';
import '../features/catalog/domain/repositories/catalog_repository.dart';
import '../features/catalog/domain/usecases/get_catalog_products.dart';
import '../features/catalog/presentation/bloc/catalog_bloc.dart';
import '../features/catalog/presentation/bloc/catalog_event.dart';
import '../features/home/domain/repositories/home_repository.dart';
import '../features/home/domain/usecases/get_home_feed.dart';
import '../features/home/presentation/bloc/home_bloc.dart';
import '../features/home/presentation/bloc/home_event.dart';
import '../features/laptops/domain/repositories/laptops_repository.dart';
import '../features/laptops/domain/usecases/get_laptops.dart';
import '../features/laptops/presentation/bloc/laptops_bloc.dart';
import '../features/laptops/presentation/bloc/laptops_event.dart';
import '../features/navigation/presentation/cubit/navigation_cubit.dart';
import '../features/product/domain/repositories/product_repository.dart';
import '../features/profile/domain/repositories/profile_repository.dart';
import '../features/profile/domain/usecases/get_profile_summary.dart';
import '../features/profile/presentation/bloc/profile_bloc.dart';
import '../features/profile/presentation/bloc/profile_event.dart';
import '../features/splash/presentation/pages/splash_page.dart';

class Tagme3aApp extends StatelessWidget {
  const Tagme3aApp({
    super.key,
    required this.dependencies,
    required this.sharedPreferences,
  });

  final AppDependencies dependencies;
  final SharedPreferences sharedPreferences;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<HomeRepository>.value(
          value: dependencies.homeRepository,
        ),
        RepositoryProvider<CatalogRepository>.value(
          value: dependencies.catalogRepository,
        ),
        RepositoryProvider<ProductRepository>.value(
          value: dependencies.productRepository,
        ),
        RepositoryProvider<BuilderRepository>.value(
          value: dependencies.builderRepository,
        ),
        RepositoryProvider<LaptopsRepository>.value(
          value: dependencies.laptopsRepository,
        ),
        RepositoryProvider<AlertsRepository>.value(
          value: dependencies.alertsRepository,
        ),
        RepositoryProvider<ProfileRepository>.value(
          value: dependencies.profileRepository,
        ),
        RepositoryProvider<SharedPreferences>.value(value: sharedPreferences),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => NavigationCubit()),
          BlocProvider(
            create: (context) => HomeBloc(
              getHomeFeed: GetHomeFeed(context.read<HomeRepository>()),
            )..add(const HomeStarted()),
          ),
          BlocProvider(
            create: (context) => CatalogBloc(
              getCatalogProducts: GetCatalogProducts(
                context.read<CatalogRepository>(),
              ),
            )..add(const CatalogStarted()),
          ),
          BlocProvider(
            create: (context) => BuilderBloc(
              getInitialBuild: GetInitialBuild(
                context.read<BuilderRepository>(),
              ),
              getBuildOptions: GetBuildOptions(
                context.read<BuilderRepository>(),
              ),
            )..add(const BuilderStarted()),
          ),
          BlocProvider(
            create: (context) => LaptopsBloc(
              getLaptops: GetLaptops(context.read<LaptopsRepository>()),
            )..add(const LaptopsStarted()),
          ),
          BlocProvider(
            create: (context) => AlertsBloc(
              getPriceAlerts: GetPriceAlerts(context.read<AlertsRepository>()),
            )..add(const AlertsStarted()),
          ),
          BlocProvider(
            create: (_) =>
                AuthBloc(FirebaseAuthRepository())..add(const AuthStarted()),
          ),
          BlocProvider(
            create: (context) => FavoritesCubit(
              catalogRepository: context.read<CatalogRepository>(),
              preferences: context.read<SharedPreferences>(),
            ),
          ),
          BlocProvider(
            create: (context) => ProfileBloc(
              getProfileSummary: GetProfileSummary(
                context.read<ProfileRepository>(),
              ),
            )..add(const ProfileStarted()),
          ),
        ],
        child: const _Tagme3aView(),
      ),
    );
  }
}

class _Tagme3aView extends StatelessWidget {
  const _Tagme3aView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          previous.user?.uid != current.user?.uid,
      listener: (context, state) =>
          context.read<FavoritesCubit>().selectAccount(state.user?.uid),
      child: MaterialApp(
        title: 'تجميعة',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        scrollBehavior: const AppScrollBehavior(),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const SplashPage(),
      ),
    );
  }
}
