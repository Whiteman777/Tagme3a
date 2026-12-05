import 'dart:convert';
import 'dart:io';

class BackendAuthResult {
  const BackendAuthResult({
    required this.statusCode,
    required this.body,
  });

  final int statusCode;
  final String body;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}

class BackendAuthClient {
  BackendAuthClient({HttpClient? httpClient})
      : _httpClient = httpClient ?? HttpClient();

  final HttpClient _httpClient;

  Future<BackendAuthResult> me({
    required String baseUrl,
    required String idToken,
  }) async {
    final uri = Uri.parse(_join(baseUrl, '/api/v1/auth/me'));
    final request = await _httpClient.getUrl(uri);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close();
    final body = await utf8.decoder.bind(response).join();
    return BackendAuthResult(statusCode: response.statusCode, body: body);
  }

  Future<BackendAuthResult> sync({
    required String baseUrl,
    required String idToken,
  }) async {
    final uri = Uri.parse(_join(baseUrl, '/api/v1/auth/sync'));
    final request = await _httpClient.postUrl(uri);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
    request.write('{}');
    final response = await request.close();
    final body = await utf8.decoder.bind(response).join();
    return BackendAuthResult(statusCode: response.statusCode, body: body);
  }

  void close({bool force = false}) => _httpClient.close(force: force);

  static String _join(String baseUrl, String path) {
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final suffix = path.startsWith('/') ? path : '/$path';
    return '$base$suffix';
  }
}
