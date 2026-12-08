import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

import '../storage/app_preferences.dart';

class AppLocaleController extends ChangeNotifier {
  AppLocaleController(this._preferences) {
    intl.Intl.defaultLocale = 'en';
    _load();
  }

  final AppPreferences _preferences;
  Locale _locale = const Locale('en');
  bool _hasSelection = false;

  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';

  Future<void> _load() async {
    String? saved;
    try {
      saved = await _preferences.getLocale();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'app localization',
          context: ErrorDescription('while reading the saved app language'),
        ),
      );
      return;
    }
    if (_hasSelection) return;
    if (saved == 'ar_EG') {
      _locale = const Locale('ar', 'EG');
    } else if (saved == 'en') {
      _locale = const Locale('en');
    } else {
      return;
    }
    intl.Intl.defaultLocale = _locale.toString();
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    final normalized = locale.languageCode == 'ar'
        ? const Locale('ar', 'EG')
        : const Locale('en');
    if (_locale == normalized) {
      _hasSelection = true;
      return;
    }
    await _preferences.setLocale(
      normalized.languageCode == 'ar' ? 'ar_EG' : 'en',
    );
    _hasSelection = true;
    if (_locale == normalized) return;
    _locale = normalized;
    intl.Intl.defaultLocale = normalized.toString();
    notifyListeners();
  }
}

class AppLocaleScope extends InheritedNotifier<AppLocaleController> {
  const AppLocaleScope({
    super.key,
    required AppLocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppLocaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLocaleScope>();
    assert(scope != null, 'AppLocaleScope is missing from the widget tree');
    return scope!.notifier!;
  }
}
