import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../features/alerts/domain/repositories/alerts_repository.dart';
import '../../features/product/domain/repositories/product_repository.dart';
import 'fcm_token_service.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_extensions.dart';

class PushNotificationService {
  PushNotificationService({
    required AlertsRepository alertsRepository,
    required ProductRepository productRepository,
    required GlobalKey<NavigatorState> navigatorKey,
    required GlobalKey<ScaffoldMessengerState> messengerKey,
    FirebaseMessaging? messaging,
  }) : _alertsRepository = alertsRepository,
       _productRepository = productRepository,
       _navigatorKey = navigatorKey,
       _messengerKey = messengerKey,
       _messaging = messaging;

  final AlertsRepository _alertsRepository;
  final ProductRepository _productRepository;
  final GlobalKey<NavigatorState> _navigatorKey;
  final GlobalKey<ScaffoldMessengerState> _messengerKey;
  final FirebaseMessaging? _messaging;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<User?>? _authSubscription;

  Future<void> start() async {
    if (Firebase.apps.isEmpty) return;
    final messaging = _messaging ?? FirebaseMessaging.instance;
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      _showForegroundMessage,
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => unawaited(_openProduct(message)),
    );
    _tokenSubscription = messaging.onTokenRefresh.listen(
      (token) => unawaited(_registerToken(token)),
    );
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) unawaited(_registerCurrentToken(messaging));
    });

    await _registerCurrentToken(messaging);
    try {
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_openProduct(initialMessage));
        });
      }
    } catch (_) {
      _showMessage('notificationOpenCheckFailed');
    }
  }

  void _showForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    final title = _localizedPushTitle(notification?.title);
    final body = _localizedPushBody(notification?.body, message.data);
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(body == null || body.isEmpty ? title : '$title\n$body'),
        action: SnackBarAction(
          label: _localized('notificationOpenAction'),
          onPressed: () => unawaited(_openProduct(message)),
        ),
      ),
    );
  }

  Future<void> _registerCurrentToken(FirebaseMessaging messaging) async {
    try {
      final settings = await messaging.getNotificationSettings();
      final authorization = settings.authorizationStatus;
      if (authorization != AuthorizationStatus.authorized &&
          authorization != AuthorizationStatus.provisional) {
        return;
      }
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) await _registerToken(token);
    } catch (_) {
      _showMessage('notificationRestoreFailed');
    }
  }

  Future<void> _registerToken(String token) async {
    if (FirebaseAuth.instance.currentUser == null) return;
    try {
      await _alertsRepository.registerDeviceToken(token, fcmPlatformLabel());
    } catch (_) {
      _showMessage('notificationRegistrationFailed');
    }
  }

  Future<void> _openProduct(RemoteMessage message) async {
    final slug = message.data['product_slug']?.toString();
    if (slug == null || slug.isEmpty) {
      _showMessage('notificationProductUnavailable');
      return;
    }
    try {
      final product = await _productRepository.getProductById(slug);
      _navigatorKey.currentState?.push(AppRoutes.product(product));
    } catch (_) {
      _showMessage('notificationProductOpenFailed');
    }
  }

  void _showMessage(String message) {
    _messengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(_localized(message))),
    );
  }

  String _localizedPushTitle(String? title) {
    final context =
        _navigatorKey.currentContext ?? _messengerKey.currentContext;
    final l10n = context == null ? null : AppLocalizations.of(context);
    if (l10n == null) return title ?? 'notificationDefaultTitle';
    if (title == null || title.isEmpty) return l10n.notificationDefaultTitle;
    if (!l10n.localeName.startsWith('ar')) {
      final match = RegExp(r'^انخفض سعر (.+)$').firstMatch(title);
      if (match != null) return l10n.priceDropTitle(match.group(1)!);
    }
    return title;
  }

  String? _localizedPushBody(String? body, Map<String, dynamic> data) {
    final context =
        _navigatorKey.currentContext ?? _messengerKey.currentContext;
    final l10n = context == null ? null : AppLocalizations.of(context);
    if (body == null || body.isEmpty || l10n == null) return body;
    if (l10n.localeName.startsWith('ar')) return body;

    final current = int.tryParse('${data['price_egp'] ?? ''}');
    if (current == null) return body;
    final currentText = l10n.formatEgp(current);
    final previous = int.tryParse('${data['previous_price_egp'] ?? ''}');
    if (previous != null && previous > current) {
      final percent = ((previous - current) / previous * 100).round();
      return l10n.priceDropNotificationBody(
        currentText,
        l10n.formatEgp(previous),
        '$percent',
      );
    }
    if (body.contains('وصل لهدفك')) {
      return l10n.priceTargetNotificationBody(currentText);
    }
    if (body.startsWith('السعر الآن')) {
      return l10n.priceUpdateNotificationBody(currentText);
    }
    return body;
  }

  String _localized(String key) {
    final context =
        _navigatorKey.currentContext ?? _messengerKey.currentContext;
    final l10n = context == null ? null : AppLocalizations.of(context);
    if (l10n == null) return key;
    return switch (key) {
      'notificationDefaultTitle' => l10n.notificationDefaultTitle,
      'notificationOpenAction' => l10n.notificationOpenAction,
      'notificationOpenCheckFailed' => l10n.notificationOpenCheckFailed,
      'notificationRestoreFailed' => l10n.notificationRestoreFailed,
      'notificationRegistrationFailed' => l10n.notificationRegistrationFailed,
      'notificationProductUnavailable' => l10n.notificationProductUnavailable,
      'notificationProductOpenFailed' => l10n.notificationProductOpenFailed,
      _ => key,
    };
  }

  void dispose() {
    unawaited(_foregroundSubscription?.cancel());
    unawaited(_openedSubscription?.cancel());
    unawaited(_tokenSubscription?.cancel());
    unawaited(_authSubscription?.cancel());
  }
}
