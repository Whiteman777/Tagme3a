import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:tagme3a/core/utils/currency.dart';

void main() {
  tearDown(() {
    Intl.defaultLocale = null;
  });

  test('formats EGP labels for the selected app language', () {
    Intl.defaultLocale = 'en';
    expect(formatEgp(1234), '1,234\u00A0EGP');
    expect(formatCompactEgp(1500000), '1.5 million EGP');

    Intl.defaultLocale = 'ar_EG';
    expect(formatEgp(1234), '1,234\u00A0ج.م');
    expect(formatCompactEgp(1500000), '1.5 مليون ج.م');
  });
}
