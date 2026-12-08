import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/price_alert.dart';
import 'package:tagme3a/core/domain/entities/product.dart';
import 'package:tagme3a/core/notifications/fcm_token_service.dart';
import 'package:tagme3a/features/alerts/domain/repositories/alerts_repository.dart';
import 'package:tagme3a/features/alerts/domain/usecases/get_price_alerts.dart';
import 'package:tagme3a/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:tagme3a/features/alerts/presentation/pages/alerts_page.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

void main() {
  testWidgets('notification action requests permission and reports denial', (
    tester,
  ) async {
    final repository = _AlertsRepository();
    var requested = false;

    await tester.pumpWidget(
      RepositoryProvider<AlertsRepository>.value(
        value: repository,
        child: BlocProvider(
          create: (_) => AlertsBloc(
            getPriceAlerts: GetPriceAlerts(repository),
            repository: repository,
          ),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AlertsPage(
              requestNotificationToken: () async {
                requested = true;
                return const FcmTokenStatus(permission: null, token: null);
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Alerts'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(requested, isTrue);
    expect(
      find.text(
        'Allow notifications in your device settings to receive price alerts.',
      ),
      findsOneWidget,
    );
    expect(repository.registeredToken, isNull);
  });
}

class _AlertsRepository implements AlertsRepository {
  String? registeredToken;

  @override
  Future<List<PriceAlert>> getAlerts() async => const [];

  @override
  Future<PriceAlert> createAlert(Product product) => throw UnimplementedError();

  @override
  Future<void> setActive(String id, bool active) => throw UnimplementedError();

  @override
  Future<void> deleteAlert(String id) => throw UnimplementedError();

  @override
  Future<void> registerDeviceToken(String token, String platform) async {
    registeredToken = token;
  }
}
