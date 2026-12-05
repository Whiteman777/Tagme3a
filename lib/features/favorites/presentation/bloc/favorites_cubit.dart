import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/domain/entities/product.dart';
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

  List<Product> get favoriteProducts {
    final result = <Product>[];
    for (final id in favoriteIds) {
      final product = products[id];
      if (product != null) result.add(product);
    }
    return List.unmodifiable(result);
  }

  @override
  List<Object?> get props => [favoriteIds, products, isLoading, errorMessage];
}

class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit({
    required CatalogRepository catalogRepository,
    required SharedPreferences preferences,
  }) : _catalogRepository = catalogRepository,
       _preferences = preferences,
       super(FavoritesState()) {
    _loadOperation = _load(++_loadRevision, null);
  }

  final CatalogRepository _catalogRepository;
  final SharedPreferences _preferences;
  Future<void>? _loadOperation;
  String? _accountId;
  int _loadRevision = 0;
  bool _loaded = false;

  void selectAccount(String? accountId) {
    if (_accountId == accountId && _loaded) return;
    _accountId = accountId;
    _loaded = false;
    final revision = ++_loadRevision;
    emit(FavoritesState(isLoading: true));
    _loadOperation = _load(revision, accountId);
  }

  Future<void> _load(int revision, String? accountId) async {
    try {
      final key = _keyFor(accountId);
      final ids = (_preferences.getStringList(key) ?? const <String>[]).toSet();
      if (accountId != null) {
        final guestIds =
            _preferences.getStringList(_keyFor(null)) ?? const <String>[];
        if (guestIds.isNotEmpty) {
          ids.addAll(guestIds);
          await _preferences.setStringList(key, ids.toList());
          await _preferences.remove(_keyFor(null));
        }
      }

      final catalog = await _catalogRepository.getProducts();
      if (isClosed || revision != _loadRevision) return;
      final products = {for (final product in catalog) product.id: product};
      emit(
        FavoritesState(favoriteIds: ids, products: products, isLoading: false),
      );
      _loaded = true;
    } catch (_) {
      if (isClosed || revision != _loadRevision) return;
      emit(
        FavoritesState(isLoading: false, errorMessage: 'تعذر تحميل المفضلة.'),
      );
      _loaded = true;
    }
  }

  Future<void> toggle(Product product) async {
    final accountRevision = _loadRevision;
    await _loadOperation;
    if (isClosed || accountRevision != _loadRevision) return;
    final storageKey = _keyFor(_accountId);
    final ids = Set<String>.of(state.favoriteIds);
    final products = Map<String, Product>.of(state.products);
    if (ids.remove(product.id)) {
      products.remove(product.id);
    } else {
      ids.add(product.id);
      products[product.id] = product;
    }
    emit(
      FavoritesState(favoriteIds: ids, products: products, isLoading: false),
    );
    await _preferences.setStringList(storageKey, ids.toList());
  }

  static String _keyFor(String? accountId) =>
      'tagme3a_favorites_${accountId ?? 'guest'}';
}
