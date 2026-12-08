import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/laptop.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/domain/entities/product_category.dart';
import 'package:tagme3a/features/compare/domain/entities/compare_item.dart';
import 'package:tagme3a/features/compare/presentation/bloc/compare_bloc.dart';
import 'package:tagme3a/features/compare/presentation/bloc/compare_event.dart';
import 'package:tagme3a/features/compare/presentation/pages/compare_page.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

Product _product({
  String id = 'gpu-1',
  String name = 'RX 7800 XT',
  int price = 30000,
  int? highestPrice,
  List<MerchantOffer> offers = const [],
  Map<String, String> specs = const {'vram': '16 GB', 'tdp': '263'},
}) {
  return Product(
    id: id,
    name: name,
    brand: 'Sapphire',
    category: ProductCategory.gpu,
    tagline: '',
    description: '',
    price: price,
    rating: 0,
    reviews: 0,
    stores: 2,
    highestPrice: highestPrice,
    specs: specs,
    offers: offers,
  );
}

void main() {
  group('CompareItem', () {
    test('maps product specs to Arabic labels and picks the best offer', () {
      final item = CompareItem.fromProduct(
        _product(
          highestPrice: 32000,
          offers: const [
            MerchantOffer(
              merchant: 'مول البستان',
              price: 30000,
              inStock: true,
              lastSeen: 'الآن',
            ),
            MerchantOffer(
              merchant: 'سيجما',
              price: 31500,
              inStock: true,
              lastSeen: 'الآن',
              url: 'https://sigma.example/gpu',
              isBest: true,
            ),
          ],
        ),
      );

      expect(item.specs['ذاكرة كارت الشاشة'], '16 GB');
      expect(item.specs['الاستهلاك'], '263');
      expect(item.offerUrl, 'https://sigma.example/gpu');
      expect(item.highestPrice, 32000);
    });

    test('falls back to highlighted specs when raw specs are empty', () {
      final item = CompareItem.fromProduct(
        Product(
          id: 'cpu-1',
          name: '7800X3D',
          brand: 'AMD',
          category: ProductCategory.cpu,
          tagline: '',
          description: '',
          price: 20000,
          rating: 0,
          reviews: 0,
          stores: 3,
          highlights: const ['المقبس: AM5', 'الأنوية: 8'],
        ),
      );

      expect(item.specs['المقبس'], 'AM5');
      expect(item.specs['الأنوية'], '8');
    });

    test('maps laptop fields into comparable specs', () {
      final laptop = Laptop(
        id: 'laptop-1',
        name: 'Legion 5',
        brand: 'Lenovo',
        imageAsset: 'assets/images/laptop.png',
        price: 65000,
        processor: 'Ryzen 7 7840H',
        gpu: 'RTX 4060',
        ram: '16GB',
        storage: '512GB',
        display: '15.6 165Hz',
        rating: 0,
        stores: 2,
        inStock: true,
        useCases: const [],
        useCaseScores: const {},
      );

      final item = CompareItem.fromLaptop(laptop);

      expect(item.category, ProductCategory.laptop);
      expect(item.specs['المعالج'], 'Ryzen 7 7840H');
      expect(item.specs['كارت الشاشة'], 'RTX 4060');
    });
  });

  group('CompareBloc', () {
    test('adds items up to the maximum and ignores extras', () async {
      final bloc = CompareBloc();
      final items = [
        for (var i = 0; i < 6; i++)
          CompareItem.fromProduct(_product(id: 'p$i', name: 'Product $i')),
      ];

      for (final item in items) {
        bloc.add(CompareItemToggled(item));
      }
      await emitAfterSettled(bloc);

      expect(bloc.state.items, hasLength(bloc.state.maxItems));
      expect(bloc.state.isFull, isTrue);
    });

    test('toggling a selected item removes it', () async {
      final bloc = CompareBloc();
      final item = CompareItem.fromProduct(_product());

      bloc.add(CompareItemToggled(item));
      await emitAfterSettled(bloc);
      expect(bloc.state.contains(item.id), isTrue);

      bloc.add(CompareItemToggled(item));
      await emitAfterSettled(bloc);
      expect(bloc.state.contains(item.id), isFalse);
    });

    test('removes by id and clears the list', () async {
      final bloc = CompareBloc();
      final a = CompareItem.fromProduct(_product(id: 'a'));
      final b = CompareItem.fromProduct(_product(id: 'b'));

      bloc
        ..add(CompareItemToggled(a))
        ..add(CompareItemToggled(b));
      await emitAfterSettled(bloc);
      expect(bloc.state.items, hasLength(2));

      bloc.add(CompareItemRemoved('a'));
      await emitAfterSettled(bloc);
      expect(bloc.state.items.map((item) => item.id), ['b']);

      bloc.add(CompareCleared());
      await emitAfterSettled(bloc);
      expect(bloc.state.isEmpty, isTrue);
    });
  });

  group('ComparePage', () {
    testWidgets('shows the empty state when nothing is selected', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          BlocProvider(
            create: (_) => CompareBloc(),
            child: const ComparePage(),
          ),
        ),
      );

      expect(find.text('ما فيش منتجات للمقارنة'), findsOneWidget);
    });

    testWidgets('lists selected products and their specs', (tester) async {
      final bloc = CompareBloc()
        ..add(
          CompareItemToggled(
            CompareItem.fromProduct(_product(name: 'RX 7800 XT')),
          ),
        )
        ..add(
          CompareItemToggled(
            CompareItem.fromProduct(
              _product(id: 'cpu-1', name: 'Ryzen 7 7800X3D'),
            ),
          ),
        );

      await tester.pumpWidget(
        _wrap(BlocProvider.value(value: bloc, child: const ComparePage())),
      );
      await tester.pump();

      expect(find.text('RX 7800 XT'), findsWidgets);
      expect(find.text('Ryzen 7 7800X3D'), findsWidgets);
      expect(find.text('ذاكرة كارت الشاشة'), findsWidgets);
      expect(find.text('16 GB'), findsWidgets);
    });
  });
}

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('ar', 'EG'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Directionality(textDirection: TextDirection.rtl, child: child),
  );
}

/// Lets the bloc finish processing queued events before assertions.
Future<void> emitAfterSettled(CompareBloc bloc) async {
  await Future<void>.delayed(Duration.zero);
}
