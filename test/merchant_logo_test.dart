import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/presentation/widgets/merchant_logo.dart';

void main() {
  const offer = MerchantOffer(
    merchant: 'Sigma Computer',
    merchantKey: 'sigma',
    price: 10000,
    inStock: true,
    lastSeen: 'today',
  );

  testWidgets('uses merchant initials when an offer has no store URL', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MerchantLogo(offer: offer, isBest: true)),
      ),
    );

    expect(find.text('Si'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('loads the merchant favicon and keeps initials as fallback', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MerchantLogo(
            offer: MerchantOffer(
              merchant: 'Sigma Computer',
              merchantKey: 'sigma',
              price: 10000,
              inStock: true,
              lastSeen: 'today',
              url: 'https://shop.example/product/123',
            ),
            isBest: false,
          ),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as NetworkImage).url,
      'https://shop.example/favicon.ico',
    );
    expect(find.text('Si'), findsOneWidget);
  });
}
