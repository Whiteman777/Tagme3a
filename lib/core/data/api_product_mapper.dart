import 'package:intl/intl.dart' as intl;

import '../domain/entities/product.dart';
import '../domain/entities/product_category.dart';
import '../domain/entities/spec_label.dart';

/// Maps FastAPI catalog payloads (`/api/v1/products`) onto the app's [Product]
/// entity.
///
/// Rows the app cannot represent yet (for example `peripheral` products)
/// return `null` and are skipped instead of being mislabelled.
Product? productFromListItem(Map<String, dynamic> json) {
  final slug = _text(json['slug']);
  if (slug == null || slug.isEmpty) return null;

  final category = productCategoryFromWire(json['category']);
  if (category == null) return null;

  final name = _localizedName(json);
  if (name == null) return null;

  final brand = _text(json['brand']) ?? '—';
  final merchantCount = _int(json['merchant_count']) ?? 0;
  final lowest = _int(json['lowest_price_egp']);
  final highest = _int(json['highest_price_egp']);
  final spread = _int(json['price_spread_egp']);
  final inStock = lowest != null && lowest > 0;
  final isStale = json['is_stale'] != false;

  final specs = _specs(json['specs']);
  final specValues = _specValues(json['specs']);
  final highlights = [
    for (final entry in specs) '${entry.label}: ${entry.value}',
  ];
  final tagline = specs.isNotEmpty
      ? specs.take(3).map((entry) => entry.value).join(' • ')
      : merchantCount > 0
      ? 'priceCoverage|${category.id}|$merchantCount'
      : 'category|${category.id}';

  final description =
      _text(json['description']) ??
      'productDescription|$name|$brand|$merchantCount';

  return Product(
    id: slug,
    backendId: _int(json['id']),
    name: name,
    brand: brand,
    category: category,
    tagline: tagline,
    description: description,
    imageUrl: _text(json['image_url']),
    price: lowest ?? 0,
    highestPrice: highest,
    priceSpread: spread,
    rating: 0,
    reviews: 0,
    stores: merchantCount,
    badges: [
      if (inStock) 'productBadgeInStock',
      if (!isStale) 'productBadgeVerifiedPrice',
      if (merchantCount >= 3) 'productBadgeBestCoverage',
    ],
    highlights: highlights,
    specs: specValues,
    inStock: inStock,
  );
}

/// Detail payload adds offers, price history and specs.
Product? productFromDetail(Map<String, dynamic> json) {
  final base = productFromListItem(json);
  if (base == null) return null;

  final bestOfferId = _bestOfferId(json['best_offer']);
  final offers = <MerchantOffer>[];
  final rawOffers = json['offers'];
  if (rawOffers is List) {
    for (final row in rawOffers.whereType<Map<String, dynamic>>()) {
      final offer = _offer(row, bestOfferId);
      if (offer != null) offers.add(offer);
    }
  }
  offers.sort((a, b) {
    if (a.isBest != b.isBest) return a.isBest ? -1 : 1;
    if (a.inStock != b.inStock) return a.inStock ? -1 : 1;
    return a.price.compareTo(b.price);
  });

  final history = <PricePoint>[];
  final rawHistory = json['price_history'];
  if (rawHistory is List) {
    final rows = rawHistory.whereType<Map<String, dynamic>>().toList()
      ..sort((a, b) {
        final left = _date(a['captured_at']);
        final right = _date(b['captured_at']);
        if (left == null || right == null) return 0;
        return left.compareTo(right);
      });
    for (var index = 0; index < rows.length; index++) {
      final price = _int(rows[index]['price_egp']);
      if (price == null) continue;
      history.add(PricePoint(day: index + 1, price: price));
    }
  }

  final prices = history.map((point) => point.price).toList();
  final low = prices.isEmpty ? null : prices.reduce((a, b) => a < b ? a : b);
  final high = prices.isEmpty ? null : prices.reduce((a, b) => a > b ? a : b);
  final change = prices.length >= 2 && prices.first > 0
      ? ((prices.last - prices.first) * 100 / prices.first).round()
      : null;

  return Product(
    id: base.id,
    backendId: base.backendId,
    name: base.name,
    brand: base.brand,
    category: base.category,
    tagline: base.tagline,
    description: base.description,
    imageUrl: base.imageUrl,
    price: offers.any((offer) => offer.inStock)
        ? offers
              .where((offer) => offer.inStock)
              .map((offer) => offer.price)
              .reduce((a, b) => a < b ? a : b)
        : base.price,
    highestPrice: base.highestPrice,
    priceSpread: base.priceSpread,
    oldPrice: null,
    rating: base.rating,
    reviews: base.reviews,
    stores: offers.where((offer) => offer.inStock).length,
    badges: base.badges,
    highlights: base.highlights,
    specs: base.specs,
    offers: List<MerchantOffer>.unmodifiable(offers),
    priceHistory: List<PricePoint>.unmodifiable(history),
    low30d: low,
    high30d: high,
    change30dPercent: change,
    inStock: base.inStock,
  );
}

ProductCategory? productCategoryFromWire(Object? value) {
  return switch (value) {
    'cpu' => ProductCategory.cpu,
    'gpu' => ProductCategory.gpu,
    'motherboard' => ProductCategory.motherboard,
    'ram' => ProductCategory.ram,
    'storage' => ProductCategory.storage,
    'psu' => ProductCategory.psu,
    'cooler' => ProductCategory.cooler,
    'case' => ProductCategory.pcCase,
    'laptop' => ProductCategory.laptop,
    'prebuilt' => ProductCategory.prebuilt,
    _ => null,
  };
}

MerchantOffer? _offer(Map<String, dynamic> json, int? bestOfferId) {
  final merchant = json['merchant'];
  final merchantJson = merchant is Map<String, dynamic> ? merchant : null;
  final name = _localizedName(merchantJson) ?? 'unknownMerchant';
  final price = _int(json['price_egp']);
  if (price == null) return null;
  final url = _text(json['url']);
  return MerchantOffer(
    merchant: name,
    price: price,
    inStock: json['in_stock'] == true,
    lastSeen: _relativeTime(_date(json['last_seen_at'])),
    url: url == null || url.isEmpty ? null : url,
    merchantKey: _text(merchantJson?['key']),
    isBest: bestOfferId != null && _int(json['id']) == bestOfferId,
  );
}

int? _bestOfferId(Object? value) {
  if (value is! Map<String, dynamic>) return null;
  return _int(value['id']);
}

String? _localizedName(Map<String, dynamic>? json) {
  if (json == null) return null;
  final isArabic = (intl.Intl.defaultLocale ?? 'en').startsWith('ar');
  final preferredKey = isArabic ? 'name_ar' : 'name';
  final fallbackKey = isArabic ? 'name' : 'name_ar';
  return _text(json[preferredKey]) ?? _text(json[fallbackKey]);
}

class _SpecEntry {
  const _SpecEntry(this.label, this.value);

  final String label;
  final String value;
}

List<_SpecEntry> _specs(Object? value) {
  if (value is! Map<String, dynamic>) return const [];
  final entries = <_SpecEntry>[];
  for (final entry in value.entries) {
    if (entry.key == 'power_reference_source') continue;
    final formatted = _formatSpec(entry.key, entry.value);
    if (formatted == null || formatted.isEmpty) continue;
    entries.add(_SpecEntry(productSpecLabel(entry.key), formatted));
  }
  return entries;
}

/// Raw spec values keyed by their catalog field, kept for features that need
/// exact values (`socket`, `tdp`, `wattage`, `ram_gb`, ...).
Map<String, String> _specValues(Object? value) {
  if (value is! Map<String, dynamic>) return const {};
  final values = <String, String>{};
  for (final entry in value.entries) {
    if (entry.key == 'power_reference_source') continue;
    final formatted = _formatSpec(entry.key, entry.value);
    if (formatted == null || formatted.isEmpty) continue;
    values[entry.key] = formatted;
  }
  return Map.unmodifiable(values);
}

String? _formatSpec(String key, Object? value) {
  if (value == null) return null;
  if (value is List) {
    final parts = value.map(_text).whereType<String>().toList();
    return parts.isEmpty ? null : parts.join('، ');
  }
  if (value is bool) return value ? 'specYes' : 'specNo';
  final text = _text(value);
  if (text == null || text.isEmpty) return null;
  return switch (key) {
    'capacity_gb' || 'ram_gb' || 'storage_gb' => '$text GB',
    'weight_kg' => '$text kg',
    'battery_wh' => '$text Wh',
    'length_mm' || 'height_mm' || 'max_gpu_mm' || 'max_cooler_mm' => '$text mm',
    'wattage' ||
    'tdp' ||
    'tdp_rating' ||
    'tdp_reference_w' ||
    'minimum_psu_w' => '$text W',
    'speed' => '$text MT/s',
    _ => text,
  };
}

String _relativeTime(DateTime? value) {
  if (value == null) return 'غير معروف';
  final diff = DateTime.now().toUtc().difference(value.toUtc());
  if (diff.isNegative || diff.inMinutes < 1) return 'الآن';
  if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
  if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
  if (diff.inDays < 30) return 'منذ ${diff.inDays} يوم';
  final months = (diff.inDays / 30).floor();
  return 'منذ $months شهر';
}

DateTime? _date(Object? value) {
  final text = _text(value);
  if (text == null) return null;
  return DateTime.tryParse(text);
}

String? _text(Object? value) {
  if (value == null) return null;
  if (value is String) return value.trim();
  return value.toString().trim();
}

int? _int(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  final text = value.toString().trim();
  final asInt = int.tryParse(text);
  if (asInt != null) return asInt;
  return double.tryParse(text)?.round();
}
