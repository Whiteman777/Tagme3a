import 'dart:convert';

import 'package:http/http.dart' as http;

class BackendAuthResult {
  const BackendAuthResult({required this.statusCode, required this.body});

  final int statusCode;
  final String body;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}

class BackendAuthClient {
  BackendAuthClient({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  Future<BackendAuthResult> me({
    required String baseUrl,
    required String idToken,
  }) async {
    final uri = Uri.parse(_join(baseUrl, '/api/v1/auth/me'));
    final response = await _httpClient
        .get(uri, headers: _headers(idToken))
        .timeout(const Duration(seconds: 8));
    return BackendAuthResult(
      statusCode: response.statusCode,
      body: utf8.decode(response.bodyBytes),
    );
  }

  Future<BackendAuthResult> sync({
    required String baseUrl,
    required String idToken,
  }) async {
    final uri = Uri.parse(_join(baseUrl, '/api/v1/auth/sync'));
    final response = await _httpClient
        .post(
          uri,
          headers: {..._headers(idToken), 'Content-Type': 'application/json'},
          body: '{}',
        )
        .timeout(const Duration(seconds: 8));
    return BackendAuthResult(
      statusCode: response.statusCode,
      body: utf8.decode(response.bodyBytes),
    );
  }

  Future<BackendAuthResult> deleteAccount({
    required String baseUrl,
    required String idToken,
  }) async {
    final uri = Uri.parse(_join(baseUrl, '/api/v1/auth/me'));
    final response = await _httpClient
        .delete(uri, headers: _headers(idToken))
        .timeout(const Duration(seconds: 8));
    return BackendAuthResult(
      statusCode: response.statusCode,
      body: utf8.decode(response.bodyBytes),
    );
  }

  void close() => _httpClient.close();

  Map<String, String> _headers(String idToken) => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $idToken',
  };

  static String _join(String baseUrl, String path) {
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final suffix = path.startsWith('/') ? path : '/$path';
    return '$base$suffix';
  }
}
