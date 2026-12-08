import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/entities/product.dart';
import '../../../../core/storage/app_preferences.dart';
import '../../../catalog/domain/repositories/catalog_repository.dart';

class FavoritesState extends Equatable {
  FavoritesState({
    Set<String> favoriteIds = const {},
    Map<String, Product> products = const {},
    this.isLoading = true,
    this.errorMessage,
  }) : favoriteIds = Set.unmodifiable(favoriteIds),
       products = Map.unmodifiable(products);

  final Set<String> favoriteIds;
  final Map<String, Product> products;
  final bool isLoading;
  final String? errorMessage;

  bool contains(String productId) => favoriteIds.contains(productId);

  List<Product> get favoriteProducts => List.unmodifiable([
    for (final id in favoriteIds)
      if (products[id] case final product?) product,
  ]);

  @override
  List<Object?> get props => [favoriteIds, products, isLoading, errorMessage];
}

class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit({
    required CatalogRepository catalogRepository,
    required AppPreferences preferences,
    String? accountId,
  }) : _catalogRepository = catalogRepository,
       _preferences = preferences,
       _accountId = accountId,
       super(FavoritesState()) {
    _loadOperation = _loadFavoriteIds(++_loadRevision, accountId);
  }

  final CatalogRepository _catalogRepository;
  final AppPreferences _preferences;
  Future<void> _loadOperation = Future<void>.value();
  Future<void> _toggleOperation = Future<void>.value();
  String? _accountId;
  int _loadRevision = 0;
  bool _loaded = false;

  void selectAccount(String? accountId) {
    if (_accountId == accountId && (_loaded || state.isLoading)) return;
    _accountId = accountId;
    _loaded = false;
    final revision = ++_loadRevision;
    emit(FavoritesState(isLoading: true));
    _loadOperation = _loadFavoriteIds(revision, accountId);
  }

  Future<void> loadProducts() async {
    await _loadOperation;
    if (isClosed) return;
    if (state.errorMessage == 'favoritesStorageLoadFailed') return;
    final revision = _loadRevision;
    emit(
      FavoritesState(
        favoriteIds: state.favoriteIds,
        products: state.products,
        isLoading: true,
      ),
    );
    try {
      final catalog = await _catalogRepository.getProducts();
      if (isClosed || revision != _loadRevision) return;
      emit(
        FavoritesState(
          favoriteIds: state.favoriteIds,
          products: {for (final product in catalog) product.id: product},
          isLoading: false,
        ),
      );
    } catch (_) {
      if (isClosed || revision != _loadRevision) return;
      emit(
        FavoritesState(
          favoriteIds: state.favoriteIds,
          products: state.products,
          isLoading: false,
          errorMessage: 'favoritesProductsLoadFailed',
        ),
      );
    }
  }

  Future<void> reload() async {
    _loaded = false;
    final revision = ++_loadRevision;
    emit(FavoritesState(isLoading: true));
    _loadOperation = _loadFavoriteIds(revision, _accountId);
    await _loadOperation;
    if (state.errorMessage == null) await loadProducts();
  }

  Future<bool> toggle(Product product) {
    final operation = _toggleOperation.then((_) => _toggle(product));
    _toggleOperation = operation.then<void>((_) {});
    return operation;
  }

  Future<void> _loadFavoriteIds(int revision, String? accountId) async {
    try {
      final ids = (await _preferences.getFavoriteProductIds(accountId)).toSet();
      if (isClosed || revision != _loadRevision) return;

      if (accountId != null) {
        final guestIds = await _preferences.getFavoriteProductIds(null);
        if (isClosed || revision != _loadRevision) return;
        if (guestIds.isNotEmpty) {
          ids.addAll(guestIds);
          await _preferences.setFavoriteProductIds(accountId, ids.toList());
          if (isClosed || revision != _loadRevision) return;
          await _preferences.clearFavoriteProductIds(null);
        }
      }

      if (isClosed || revision != _loadRevision) return;
      emit(FavoritesState(favoriteIds: ids, isLoading: false));
      _loaded = true;
    } catch (_) {
      if (isClosed || revision != _loadRevision) return;
      emit(
        FavoritesState(
          isLoading: false,
          errorMessage: 'favoritesStorageLoadFailed',
        ),
      );
    }
  }

  Future<bool> _toggle(Product product) async {
    final revision = _loadRevision;
    await _loadOperation;
    if (isClosed ||
        revision != _loadRevision ||
        state.errorMessage == 'favoritesStorageLoadFailed') {
      return false;
    }

    final ids = Set<String>.of(state.favoriteIds);
    final products = Map<String, Product>.of(state.products);
    if (ids.remove(product.id)) {
      products.remove(product.id);
    } else {
      ids.add(product.id);
      products[product.id] = product;
    }

    try {
      await _preferences.setFavoriteProductIds(_accountId, ids.toList());
      if (isClosed || revision != _loadRevision) return false;
      emit(
        FavoritesState(favoriteIds: ids, products: products, isLoading: false),
      );
      return true;
    } catch (_) {
      if (isClosed || revision != _loadRevision) return false;
      emit(
        FavoritesState(
          favoriteIds: state.favoriteIds,
          products: state.products,
          isLoading: false,
          errorMessage: 'favoritesSaveFailed',
        ),
      );
      return false;
    }
  }
}
