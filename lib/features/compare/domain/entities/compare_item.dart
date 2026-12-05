import 'package:equatable/equatable.dart';

import '../../../../core/domain/entities/laptop.dart';
import '../../../../core/domain/entities/product.dart';
import '../../../../core/domain/entities/product_category.dart';
import '../../../../core/domain/entities/spec_label.dart';

/// A product or laptop normalised for side-by-side comparison.
class CompareItem extends Equatable {
  const CompareItem({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.price,
    required this.stores,
    required this.inStock,
    required this.specs,
    this.imageAsset,
    this.imageUrl,
    this.highestPrice,
    this.offerUrl,
  });

  factory CompareItem.fromProduct(Product product) {
    final specs = <String, String>{};
    for (final entry in product.specs.entries) {
      final value = entry.value.trim();
      if (value.isEmpty || value == '—') continue;
      specs.putIfAbsent(productSpecLabel(entry.key), () => value);
    }
    if (specs.isEmpty) {
      for (final highlight in product.highlights) {
        final separator = highlight.indexOf(':');
        if (separator <= 0) continue;
        final label = highlight.substring(0, separator).trim();
        final value = highlight.substring(separator + 1).trim();
        if (label.isEmpty || value.isEmpty) continue;
        specs.putIfAbsent(label, () => value);
      }
    }

    return CompareItem(
      id: product.id,
      name: product.name,
      brand: product.brand,
      category: product.category,
      price: product.price,
      highestPrice: product.highestPrice,
      stores: product.stores,
      inStock: product.inStock,
      imageAsset: product.imageAsset,
      imageUrl: product.imageUrl,
      offerUrl: _bestOfferUrl(product),
      specs: Map.unmodifiable(specs),
    );
  }

  factory CompareItem.fromLaptop(Laptop laptop) {
    final specs = <String, String>{
      'المعالج': laptop.processor,
      'كارت الشاشة': laptop.gpu,
      'الرامات': laptop.ram,
      'التخزين': laptop.storage,
      'الشاشة': laptop.display,
    }..removeWhere((_, value) => value.trim().isEmpty || value == '—');

    return CompareItem(
      id: laptop.id,
      name: laptop.name,
      brand: laptop.brand,
      category: ProductCategory.laptop,
      price: laptop.price,
      stores: laptop.stores,
      inStock: laptop.inStock,
      imageAsset: laptop.imageAsset,
      imageUrl: laptop.imageUrl,
      specs: Map.unmodifiable(specs),
    );
  }

  final String id;
  final String name;
  final String brand;
  final ProductCategory category;
  final int price;
  final int? highestPrice;
  final int stores;
  final bool inStock;
  final String? imageAsset;
  final String? imageUrl;
  final String? offerUrl;

  /// Arabic spec label to formatted value, in display order.
  final Map<String, String> specs;

  @override
  List<Object?> get props => [
    id,
    name,
    brand,
    category,
    price,
    highestPrice,
    stores,
    inStock,
    imageAsset,
    imageUrl,
    offerUrl,
    specs,
  ];
}

String? _bestOfferUrl(Product product) {
  for (final offer in product.offers) {
    if (offer.isBest && offer.url != null && offer.url!.isNotEmpty) {
      return offer.url;
    }
  }
  for (final offer in product.offers) {
    if (offer.inStock && offer.url != null && offer.url!.isNotEmpty) {
      return offer.url;
    }
  }
  return null;
}
