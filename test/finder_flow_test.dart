import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart' hide FinderResult;
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/finder/domain/entities/finder_request.dart';
import 'package:tagme3a/features/finder/domain/entities/finder_result.dart';
import 'package:tagme3a/features/finder/domain/repositories/finder_repository.dart';
import 'package:tagme3a/features/finder/presentation/bloc/finder_bloc.dart';
import 'package:tagme3a/features/finder/presentation/bloc/finder_event.dart';
import 'package:tagme3a/features/finder/presentation/pages/device_selection_page.dart';
import 'package:tagme3a/features/finder/presentation/pages/finder_results_page.dart';

class _StubFinderRepository implements FinderRepository {
  _StubFinderRepository(this.resultFor);

  final FinderResult Function(FinderRequest request) resultFor;

  @override
  Future<FinderResult> find(FinderRequest request) async => resultFor(request);
}

Widget _wrap(FinderBloc bloc, Widget child) {
  return BlocProvider<FinderBloc>.value(
    value: bloc,
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

void main() {
  testWidgets('runs the wizard and shows laptop results from the repository', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _StubFinderRepository((request) {
      return FinderResult(
        request: request,
        laptops: const [
          FinderLaptop(
            id: '1',
            name: 'Lenovo LOQ 15IRX9',
            brand: 'Lenovo',
            priceEgp: 55999,
            score: 88,
            merchantKey: 'sigma',
            specs: ['RTX 4060', '16GB RAM'],
            reasons: ['أداء قوي مقابل السعر'],
          ),
        ],
        fromBackend: true,
      );
    });
    final bloc = FinderBloc(repository: repository);
    addTearDown(bloc.close);

    await tester.pumpWidget(_wrap(bloc, const DeviceSelectionPage()));

    expect(find.text('اختار جهازك المناسب'), findsOneWidget);

    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.textContaining('اختار لابتوب أو كمبيوتر'), findsOneWidget);

    // Let the validation snackbar disappear before touching the sticky CTA.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.tap(find.text('لابتوب'));
    await tester.pumpAndSettle();
    expect(bloc.state.request.device, FinderDevice.laptop);

    await tester.drag(find.byType(ListView).first, const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الألعاب'));
    await tester.pumpAndSettle();
    expect(bloc.state.request.usages, contains(FinderUsage.gaming));

    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    expect(find.text('متطلباتك'), findsOneWidget);
    expect(find.text('أهم أولوية'), findsOneWidget);

    await tester.tap(find.text('اعرض الترشيحات'));
    await tester.pumpAndSettle();

    expect(find.text('ترشيحاتك'), findsOneWidget);
    expect(find.text('Lenovo LOQ 15IRX9'), findsOneWidget);
    expect(find.text('الاختيار الأول'), findsOneWidget);
    expect(find.text('تطابق 88%'), findsOneWidget);
    expect(find.textContaining('الترشيحات جاية مباشرة'), findsOneWidget);
  });

  testWidgets('renders desktop build components from the repository', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _StubFinderRepository((request) {
      return FinderResult(
        request: request,
        builds: const [
          FinderBuild(
            totalEgp: 72500,
            compatible: true,
            complete: true,
            estimatedLoadW: 420,
            recommendedPsuW: 600,
            score: 93,
            components: [
              FinderComponent(
                slot: 'cpu',
                name: 'Intel Core i5-13400F',
                brand: 'Intel',
                priceEgp: 9500,
              ),
              FinderComponent(
                slot: 'gpu',
                name: 'RTX 4060 8GB',
                brand: 'NVIDIA',
                priceEgp: 19000,
              ),
            ],
          ),
        ],
        fromBackend: true,
      );
    });
    final bloc = FinderBloc(repository: repository);
    addTearDown(bloc.close);

    bloc.add(const FinderDeviceChanged(FinderDevice.desktop));
    bloc.add(const FinderUsageToggled(FinderUsage.gaming));
    await bloc.stream.firstWhere((state) => state.request.isValid);
    bloc.add(const FinderSubmitted());

    await tester.pumpWidget(_wrap(bloc, const FinderResultsPage()));
    await tester.pumpAndSettle();

    expect(find.text('ترشيحاتك'), findsOneWidget);
    expect(find.textContaining('72,500'), findsOneWidget);
    expect(find.text('Intel Core i5-13400F'), findsOneWidget);
    expect(find.text('RTX 4060 8GB'), findsOneWidget);
    expect(find.text('متوافقة'), findsOneWidget);
  });
}
