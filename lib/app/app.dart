import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/di/app_dependencies.dart';
import '../core/notifications/push_notification_service.dart';
import '../core/presentation/app_locale_controller.dart';
import '../core/presentation/app_scroll_behavior.dart';
import '../core/presentation/widgets/app_snack.dart';
import '../core/storage/app_preferences.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../features/alerts/domain/repositories/alerts_repository.dart';
import '../features/alerts/domain/usecases/get_price_alerts.dart';
import '../features/alerts/presentation/bloc/alerts_bloc.dart';
import '../features/alerts/presentation/bloc/alerts_event.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/bloc/auth_event.dart';
import '../features/auth/presentation/bloc/auth_state.dart';
import '../features/builder/domain/repositories/builder_repository.dart';
import '../features/builder/domain/usecases/get_builder_data.dart';
import '../features/builder/presentation/bloc/builder_bloc.dart';
import '../features/builder/presentation/bloc/builder_event.dart';
import '../features/catalog/domain/repositories/catalog_repository.dart';
import '../features/catalog/domain/usecases/get_catalog_products.dart';
import '../features/catalog/presentation/bloc/catalog_bloc.dart';
import '../features/catalog/presentation/bloc/catalog_event.dart';
import '../features/compare/presentation/bloc/compare_bloc.dart';
import '../features/finder/domain/repositories/finder_repository.dart';
import '../features/finder/presentation/bloc/finder_bloc.dart';
import '../features/favorites/presentation/bloc/favorites_cubit.dart';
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
import '../features/saved_builds/data/saved_build_repository.dart';
import '../l10n/app_localizations.dart';
import 'app_gate.dart';

class Tagme3aApp extends StatefulWidget {
  const Tagme3aApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<Tagme3aApp> createState() => _Tagme3aAppState();
}

class _Tagme3aAppState extends State<Tagme3aApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final PushNotificationService _pushNotifications =
      PushNotificationService(
        alertsRepository: widget.dependencies.alertsRepository,
        productRepository: widget.dependencies.productRepository,
        navigatorKey: _navigatorKey,
        messengerKey: _messengerKey,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_pushNotifications.start());
    });
  }

  @override
  void dispose() {
    _pushNotifications.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<HomeRepository>.value(
          value: widget.dependencies.homeRepository,
        ),
        RepositoryProvider<CatalogRepository>.value(
          value: widget.dependencies.catalogRepository,
        ),
        RepositoryProvider<ProductRepository>.value(
          value: widget.dependencies.productRepository,
        ),
        RepositoryProvider<BuilderRepository>.value(
          value: widget.dependencies.builderRepository,
        ),
        RepositoryProvider<LaptopsRepository>.value(
          value: widget.dependencies.laptopsRepository,
        ),
        RepositoryProvider<AlertsRepository>.value(
          value: widget.dependencies.alertsRepository,
        ),
        RepositoryProvider<FinderRepository>.value(
          value: widget.dependencies.finderRepository,
        ),
        RepositoryProvider<AuthRepository>.value(
          value: widget.dependencies.authRepository,
        ),
        RepositoryProvider<AppPreferences>.value(
          value: widget.dependencies.preferences,
        ),
        RepositoryProvider<SavedBuildRepository>.value(
          value: widget.dependencies.savedBuildRepository,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => NavigationCubit()),
          BlocProvider(create: (_) => CompareBloc()),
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
              repository: context.read<AlertsRepository>(),
            )..add(const AlertsStarted()),
          ),
          BlocProvider(
            create: (context) =>
                FinderBloc(repository: context.read<FinderRepository>()),
          ),
          BlocProvider(
            create: (context) =>
                AuthBloc(context.read<AuthRepository>())
                  ..add(const AuthStarted()),
          ),
          BlocProvider(
            create: (context) => FavoritesCubit(
              catalogRepository: context.read<CatalogRepository>(),
              preferences: context.read<AppPreferences>(),
              accountId: context.read<AuthBloc>().state.user?.uid,
            ),
          ),
        ],
        child: _Tagme3aView(
          preferences: widget.dependencies.preferences,
          navigatorKey: _navigatorKey,
          messengerKey: _messengerKey,
        ),
      ),
    );
  }
}

class _Tagme3aView extends StatefulWidget {
  const _Tagme3aView({
    required this.preferences,
    required this.navigatorKey,
    required this.messengerKey,
  });

  final AppPreferences preferences;
  final GlobalKey<NavigatorState> navigatorKey;
  final GlobalKey<ScaffoldMessengerState> messengerKey;

  @override
  State<_Tagme3aView> createState() => _Tagme3aViewState();
}

class _Tagme3aViewState extends State<_Tagme3aView> {
  late final AppLocaleController _localeController = AppLocaleController(
    widget.preferences,
  );
  @override
  void dispose() {
    _localeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _localeController,
      builder: (context, child) => AppLocaleScope(
        controller: _localeController,
        child: MaterialApp(
          navigatorKey: widget.navigatorKey,
          scaffoldMessengerKey: widget.messengerKey,
          title: 'Tagme3a',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
              systemNavigationBarColor: AppColors.background,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
            child: child ?? const SizedBox.shrink(),
          ),
          scrollBehavior: const AppScrollBehavior(),
          locale: _localeController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MultiBlocListener(
            listeners: [
              BlocListener<AuthBloc, AuthState>(
                listenWhen: (previous, current) =>
                    previous.user?.uid != current.user?.uid,
                listener: (context, state) => context
                    .read<FavoritesCubit>()
                    .selectAccount(state.user?.uid),
              ),
              BlocListener<FavoritesCubit, FavoritesState>(
                listenWhen: (previous, current) =>
                    previous.errorMessage != current.errorMessage &&
                    current.errorMessage != null,
                listener: (context, state) {
                  final l10n = AppLocalizations.of(context)!;
                  final message = switch (state.errorMessage) {
                    'favoritesStorageLoadFailed' ||
                    'favoritesProductsLoadFailed' => l10n.favoritesLoadFailed,
                    'favoritesSaveFailed' => l10n.favoritesSaveFailed,
                    _ => l10n.genericError,
                  };
                  AppSnack.show(
                    context,
                    message,
                    icon: Icons.error_outline_rounded,
                  );
                },
              ),
            ],
            child: AppGate(preferences: widget.preferences),
          ),
        ),
      ),
    );
  }
}
