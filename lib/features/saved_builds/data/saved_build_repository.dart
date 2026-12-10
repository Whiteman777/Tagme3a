import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/api_config.dart';
import '../domain/saved_build.dart';

class SavedBuildRepository {
  SavedBuildRepository({
    SharedPreferencesAsync? preferences,
    http.Client? client,
    String? baseUrl,
    Future<String?> Function()? tokenProvider,
    Future<String?> Function(String key)? readPreference,
    Future<void> Function(String key, String value)? writePreference,
  }) : _preferences = preferences,
       _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.baseUrl,
       _tokenProvider = tokenProvider,
       _readPreference = readPreference,
       _writePreference = writePreference;

  static const _storageKey = 'tagme3a.saved_recommendations.v1';

  final SharedPreferencesAsync? _preferences;
  final http.Client _client;
  final String _baseUrl;
  final Future<String?> Function()? _tokenProvider;
  final Future<String?> Function(String key)? _readPreference;
  final Future<void> Function(String key, String value)? _writePreference;

  Future<String?> _getPreference(String key) {
    final readPreference = _readPreference;
    if (readPreference != null) return readPreference(key);
    return (_preferences ?? SharedPreferencesAsync()).getString(key);
  }

  Future<void> _setPreference(String key, String value) {
    final writePreference = _writePreference;
    if (writePreference != null) return writePreference(key, value);
    return (_preferences ?? SharedPreferencesAsync()).setString(key, value);
  }

  Future<String?> _accessToken() async {
    final provider = _tokenProvider;
    if (provider != null) return provider();
    if (Firebase.apps.isEmpty) return null;
    final user = FirebaseAuth.instance.currentUser;
    return user?.getIdToken();
  }

  Future<List<SavedRecommendation>> getAll() async {
    final token = await _accessToken();
    if (token == null) return _readCache();

    final response = await _client
        .get(
          Uri.parse('$_baseUrl/api/v1/builder/recommendations'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw Exception(
        'Saved recommendations request failed (${response.statusCode}).',
      );
    }

    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! List) {
      throw const FormatException('Unexpected saved recommendations response.');
    }
    final remote = payload
        .whereType<Map<String, dynamic>>()
        .map(SavedRecommendation.fromJson)
        .toList();

    for (final local in (await _readCache()).where(_isUnmigratedLocal)) {
      if (_containsEquivalent(remote, local)) continue;
      remote.add(await _createRemote(local, token));
    }

    final recommendations = _deduplicateItems(remote)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _writeCache(recommendations);
    return recommendations;
  }

  Future<SavedRecommendation> save(SavedRecommendation item) async {
    final normalizedItem = _withNormalizedName(item);
    final token = await _accessToken();
    if (token == null) {
      final existing = await _readCache();
      final duplicate = _findSavedStandaloneProduct(existing, normalizedItem);
      if (duplicate != null) return duplicate;
      final saved = _deduplicateItems([
        normalizedItem,
        ...existing.where((row) => row.id != normalizedItem.id),
      ]);
      await _writeCache(saved);
      return normalizedItem;
    }

    final existing = await getAll();
    final duplicate = _findSavedStandaloneProduct(existing, normalizedItem);
    if (duplicate != null) return duplicate;
    final remote = await _createRemote(normalizedItem, token);
    await _writeCache(
      _deduplicateItems([
        remote,
        ...existing.where(
          (row) => row.id != normalizedItem.id && row.id != remote.id,
        ),
      ]),
    );
    return remote;
  }

  Future<SavedRecommendation> update(SavedRecommendation item) async {
    final normalizedItem = _withNormalizedName(item);
    final token = await _accessToken();
    if (token == null) {
      final existing = await _readCache();
      await _writeCache([
        normalizedItem,
        ...existing.where((row) => row.id != normalizedItem.id),
      ]);
      return normalizedItem;
    }

    final updated = _isUnmigratedId(normalizedItem.id)
        ? await _createRemote(normalizedItem, token)
        : await _updateRemote(normalizedItem, token);
    final existing = await _readCache();
    await _writeCache([
      updated,
      ...existing.where(
        (row) => row.id != normalizedItem.id && row.id != updated.id,
      ),
    ]);
    return updated;
  }

  Future<void> delete(String id) async {
    final token = await _accessToken();
    if (token != null && !_isUnmigratedId(id)) {
      final response = await _client
          .delete(
            Uri.parse('$_baseUrl/api/v1/builder/recommendations/$id'),
            headers: _headers(token),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 204) {
        throw Exception(
          'Deleting saved recommendation failed (${response.statusCode}).',
        );
      }
    }

    final existing = await _readCache();
    await _writeCache(existing.where((row) => row.id != id).toList());
  }

  Future<void> clearLocalCache() => _writeCache(const []);

  Future<SavedRecommendation> _createRemote(
    SavedRecommendation item,
    String token,
  ) async {
    final normalizedItem = _withNormalizedName(item);
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/v1/builder/recommendations'),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': normalizedItem.name,
            'kind': normalizedItem.kind,
            'payload': normalizedItem.payload,
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 201) {
      throw Exception('Saving recommendation failed (${response.statusCode}).');
    }
    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Unexpected saved recommendation response.');
    }
    return SavedRecommendation.fromJson(payload);
  }

  SavedRecommendation _withNormalizedName(SavedRecommendation item) {
    final name = normalizeSavedRecommendationName(item.name);
    if (name.isEmpty) {
      throw ArgumentError.value(item.name, 'name', 'must not be blank');
    }
    if (name == item.name) return item;
    return SavedRecommendation(
      id: item.id,
      name: name,
      kind: item.kind,
      createdAt: item.createdAt,
      payload: item.payload,
    );
  }

  Future<SavedRecommendation> _updateRemote(
    SavedRecommendation item,
    String token,
  ) async {
    final response = await _client
        .patch(
          Uri.parse('$_baseUrl/api/v1/builder/recommendations/${item.id}'),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode({'name': item.name, 'payload': item.payload}),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw Exception(
        'Updating saved recommendation failed (${response.statusCode}).',
      );
    }
    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Unexpected saved recommendation response.');
    }
    return SavedRecommendation.fromJson(payload);
  }

  Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  bool _isUnmigratedLocal(SavedRecommendation item) => _isUnmigratedId(item.id);

  bool _isUnmigratedId(String id) =>
      id.startsWith('desktop-') || id.startsWith('laptop-');

  bool _containsEquivalent(
    List<SavedRecommendation> remote,
    SavedRecommendation local,
  ) {
    return remote.any((item) {
      if (_sameStandaloneProduct(item, local)) return true;
      if (item.kind != local.kind || item.name != local.name) return false;
      if (local.kind == 'desktop') {
        final localIds = local.payload['product_ids'];
        final remoteIds = item.payload['product_ids'];
        return localIds is List &&
            remoteIds is List &&
            jsonEncode(localIds) == jsonEncode(remoteIds);
      }
      return jsonEncode(item.payload) == jsonEncode(local.payload);
    });
  }

  SavedRecommendation? _findSavedStandaloneProduct(
    List<SavedRecommendation> items,
    SavedRecommendation candidate,
  ) {
    if (candidate.kind != 'laptop') return null;
    for (final item in items) {
      if (_sameStandaloneProduct(item, candidate)) return item;
    }
    return null;
  }

  bool _sameStandaloneProduct(
    SavedRecommendation first,
    SavedRecommendation second,
  ) {
    if (first.kind != 'laptop' || second.kind != 'laptop') return false;
    final firstId = _laptopIdentity(first);
    return firstId != null && firstId == _laptopIdentity(second);
  }

  String? _laptopIdentity(SavedRecommendation item) {
    for (final key in const ['laptop_id', 'slug']) {
      final value = item.payload[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  List<SavedRecommendation> _deduplicateItems(
    Iterable<SavedRecommendation> items,
  ) {
    final seenLaptopIds = <String>{};
    return [
      for (final item in items)
        if (item.kind != 'laptop' ||
            _laptopIdentity(item) == null ||
            seenLaptopIds.add(_laptopIdentity(item)!))
          item,
    ];
  }

  Future<List<SavedRecommendation>> _readCache() async {
    final raw = await _getPreference(_storageKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return _deduplicateItems(
      decoded.whereType<Map<String, dynamic>>().map(
        SavedRecommendation.fromJson,
      ),
    );
  }

  Future<void> _writeCache(List<SavedRecommendation> items) async {
    await _setPreference(
      _storageKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }
}
