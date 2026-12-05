import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/api_config.dart';
import '../domain/saved_build.dart';

class SavedBuildRepository {
  SavedBuildRepository({
    SharedPreferencesAsync? preferences,
    http.Client? client,
    String? baseUrl,
  }) : _preferences = preferences,
       _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  static const _storageKey = 'tagme3a.saved_recommendations.v1';

  final SharedPreferencesAsync? _preferences;

  SharedPreferencesAsync get _safePreferences {
    final configured = _preferences;
    if (configured != null) return configured;
    return SharedPreferencesAsync();
  }

  final http.Client _client;
  final String _baseUrl;

  Future<List<SavedRecommendation>> getAll() async {
    final raw = await _safePreferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(SavedRecommendation.fromJson)
        .toList(growable: false);
  }

  Future<SavedRecommendation> save(SavedRecommendation item) async {
    final existing = await getAll();
    await _safePreferences.setString(
      _storageKey,
      jsonEncode([
        item.toJson(),
        ...existing.where((row) => row.id != item.id),
      ]),
    );

    if (item.kind == 'desktop') {
      await _syncDesktopToBackend(item);
    }
    return item;
  }

  Future<void> delete(String id) async {
    final existing = await getAll();
    await _safePreferences.setString(
      _storageKey,
      jsonEncode(
        existing
            .where((row) => row.id != id)
            .map((row) => row.toJson())
            .toList(),
      ),
    );

    final serverId = int.tryParse(id);
    if (serverId == null) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final token = await user.getIdToken();
    if (token == null) return;
    await _client
        .delete(
          Uri.parse('$_baseUrl/api/v1/builder/builds/$serverId'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 8));
  }

  Future<void> _syncDesktopToBackend(SavedRecommendation item) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final token = await user.getIdToken();
    if (token == null) return;

    final productIds =
        (item.payload['product_ids'] as List?)?.whereType<int>().toList(
          growable: false,
        ) ??
        const <int>[];
    if (productIds.isEmpty) return;

    await _client
        .post(
          Uri.parse('$_baseUrl/api/v1/builder/builds'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'name': item.name, 'product_ids': productIds}),
        )
        .timeout(const Duration(seconds: 8));
  }
}
