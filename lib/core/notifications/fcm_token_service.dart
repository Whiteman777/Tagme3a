import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class FcmTokenStatus {
  const FcmTokenStatus({
    required this.permission,
    required this.token,
    this.apnsToken,
    this.error,
  });

  final NotificationSettings? permission;
  final String? token;
  final String? apnsToken;
  final String? error;

  bool get authorized {
    final status = permission?.authorizationStatus;
    return status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
  }
}

class FcmTokenService {
  FcmTokenService({FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  Future<FcmTokenStatus> getToken({bool requestPermission = true}) async {
    try {
      NotificationSettings? settings;
      if (requestPermission) {
        settings = await _messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
      } else {
        settings = await _messaging.getNotificationSettings();
      }
      final apns = await _messaging.getAPNSToken();
      final token = await _messaging.getToken();
      return FcmTokenStatus(
        permission: settings,
        token: token,
        apnsToken: apns,
      );
    } catch (e) {
      return FcmTokenStatus(permission: null, token: null, error: e.toString());
    }
  }
}

String fcmPlatformLabel() {
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    TargetPlatform.linux ||
    TargetPlatform.macOS ||
    TargetPlatform.windows ||
    TargetPlatform.fuchsia => 'unknown',
  };
}
