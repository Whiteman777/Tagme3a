import 'package:flutter/material.dart';

import '../core/domain/entities/product.dart';
import '../features/admin/presentation/pages/admin_review_page.dart';
import '../features/alerts/presentation/pages/alerts_page.dart';
import '../features/auth/presentation/pages/auth_page.dart';
import '../features/builder/presentation/pages/builder_page.dart';
import '../features/catalog/presentation/pages/search_page.dart';
import '../features/compare/presentation/pages/compare_page.dart';
import '../features/finder/presentation/pages/device_selection_page.dart';
import '../features/favorites/presentation/pages/favorites_page.dart';
import '../features/product/presentation/pages/product_details_screen.dart';

abstract final class AppRoutes {
  static Route<void> product(Product product) {
    return MaterialPageRoute<void>(
      builder: (context) => ProductDetailsScreen(product: product),
    );
  }

  static Route<void> alerts() {
    return MaterialPageRoute<void>(builder: (context) => const AlertsPage());
  }

  static Route<void> favorites() {
    return MaterialPageRoute<void>(builder: (context) => const FavoritesPage());
  }

  static Route<void> reviewQueue() {
    return MaterialPageRoute<void>(
      builder: (context) => const AdminReviewPage(),
    );
  }

  static Route<void> builder() {
    return MaterialPageRoute<void>(builder: (context) => const BuilderPage());
  }

  static Route<void> compare() {
    return MaterialPageRoute<void>(builder: (context) => const ComparePage());
  }

  static Route<void> auth() {
    return MaterialPageRoute<void>(
      builder: (context) => const AuthPage(popOnSuccess: true),
    );
  }

  static Route<void> search() {
    return MaterialPageRoute<void>(builder: (context) => const SearchPage());
  }

  /// Guided "find my device" wizard: budget, device, usage, preferences.
  static Route<void> finder() {
    return MaterialPageRoute<void>(
      builder: (context) => const DeviceSelectionPage(),
    );
  }
}
