import 'package:shared_preferences/shared_preferences.dart';

/// Small, testable surface for the flags the startup flow needs.
abstract interface class AppPreferences {
  Future<bool> isOnboardingComplete();

  Future<void> markOnboardingComplete();

  Future<bool> isGuest();

  Future<void> setGuest(bool value);

  Future<String?> getBackendBaseUrl();

  Future<void> setBackendBaseUrl(String value);

  Future<String?> getLocale();

  Future<void> setLocale(String value);
}

class SharedPreferencesAppPreferences implements AppPreferences {
  SharedPreferencesAppPreferences({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _onboardingKey = 'onboarding_complete';
  static const _guestKey = 'guest_mode';
  static const _backendBaseUrlKey = 'backend_base_url';
  static const _localeKey = 'app_locale';

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> isOnboardingComplete() async {
    return await _preferences.getBool(_onboardingKey) ?? false;
  }

  @override
  Future<void> markOnboardingComplete() {
    return _preferences.setBool(_onboardingKey, true);
  }

  @override
  Future<bool> isGuest() async {
    return await _preferences.getBool(_guestKey) ?? false;
  }

  @override
  Future<void> setGuest(bool value) {
    return _preferences.setBool(_guestKey, value);
  }

  @override
  Future<String?> getBackendBaseUrl() async {
    final value = await _preferences.getString(_backendBaseUrlKey);
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  @override
  Future<void> setBackendBaseUrl(String value) {
    return _preferences.setString(_backendBaseUrlKey, value.trim());
  }

  @override
  Future<String?> getLocale() async => _preferences.getString(_localeKey);

  @override
  Future<void> setLocale(String value) {
    return _preferences.setString(_localeKey, value);
  }
}

/// Used by tests and by the mock composition root.
class InMemoryAppPreferences implements AppPreferences {
  InMemoryAppPreferences({
    this.onboardingComplete = false,
    this.guest = false,
    this.backendBaseUrl = 'http://10.0.2.2:8000',
    this.locale = 'en',
  });

  bool onboardingComplete;
  bool guest;
  String? backendBaseUrl;
  String locale;

  @override
  Future<bool> isOnboardingComplete() async => onboardingComplete;

  @override
  Future<void> markOnboardingComplete() async {
    onboardingComplete = true;
  }

  @override
  Future<bool> isGuest() async => guest;

  @override
  Future<void> setGuest(bool value) async {
    guest = value;
  }

  @override
  Future<String?> getBackendBaseUrl() async => backendBaseUrl;

  @override
  Future<void> setBackendBaseUrl(String value) async {
    backendBaseUrl = value.trim();
  }

  @override
  Future<String?> getLocale() async => locale;

  @override
  Future<void> setLocale(String value) async {
    locale = value;
  }
}
