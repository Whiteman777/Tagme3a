import 'package:intl/intl.dart';

final NumberFormat _decimal = NumberFormat.decimalPattern('en_US');

String formatNumber(num value) => _decimal.format(value);

bool get _isArabic => Intl.defaultLocale?.startsWith('ar') ?? false;

String formatEgp(num value) {
  final symbol = _isArabic ? 'ج.م' : 'EGP';
  return '${_decimal.format(value)}\u00A0$symbol';
}

String formatCompactEgp(num value) {
  final unit = _isArabic ? 'ج.م' : 'EGP';
  if (value >= 1000000) {
    final million = _isArabic ? 'مليون' : 'million';
    return '${(value / 1000000).toStringAsFixed(1)} $million $unit';
  }
  if (value >= 1000) {
    final thousands = value / 1000;
    final text = thousands == thousands.roundToDouble()
        ? thousands.round().toString()
        : thousands.toStringAsFixed(1);
    final thousand = _isArabic ? 'ألف' : 'thousand';
    return '$text $thousand $unit';
  }
  return formatEgp(value);
}
