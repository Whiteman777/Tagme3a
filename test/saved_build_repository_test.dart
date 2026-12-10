import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tagme3a/features/saved_builds/data/saved_build_repository.dart';
import 'package:tagme3a/features/saved_builds/domain/saved_build.dart';

SavedBuildRepository _repository({
  required Map<String, String> storage,
  required http.Client client,
}) {
  return SavedBuildRepository(
    baseUrl: 'http://test.local',
    tokenProvider: () async => 'firebase-token',
    readPreference: (key) async => storage[key],
    writePreference: (key, value) async => storage[key] = value,
    client: client,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'saves recommendations remotely and returns the server identifier',
    () async {
      final requests = <http.Request>[];
      final repository = _repository(
        storage: {},
        client: MockClient((request) async {
          requests.add(request);
          if (request.method == 'GET') return http.Response('[]', 200);
          return http.Response(
            jsonEncode({
              'id': '42',
              'name': 'Gaming desktop',
              'kind': 'desktop',
              'payload': {
                'product_ids': [1, 2],
              },
              'created_at': '2026-12-05T12:00:00Z',
              'updated_at': '2026-12-05T12:00:00Z',
            }),
            201,
          );
        }),
      );

      final saved = await repository.save(
        SavedRecommendation(
          id: 'desktop-legacy',
          name: 'Gaming desktop',
          kind: 'desktop',
          createdAt: DateTime.utc(2026, 12, 5),
          payload: {
            'product_ids': [1, 2],
          },
        ),
      );

      expect(saved.id, '42');
      expect(requests.map((request) => request.method), ['GET', 'POST']);
      expect(requests.last.url.path, '/api/v1/builder/recommendations');
      expect(requests.last.headers['authorization'], 'Bearer firebase-token');
      expect(jsonDecode(requests.last.body)['kind'], 'desktop');
    },
  );

  test('bounds long laptop titles to the backend name limit', () async {
    final requests = <http.Request>[];
    final longName = 'Gaming laptop model name ' * 8;
    final repository = _repository(
      storage: {},
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') return http.Response('[]', 200);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'id': '43',
            'name': body['name'],
            'kind': body['kind'],
            'payload': body['payload'],
            'created_at': '2026-12-05T12:00:00Z',
            'updated_at': '2026-12-05T12:00:00Z',
          }),
          201,
        );
      }),
    );

    final saved = await repository.save(
      SavedRecommendation(
        id: 'laptop-long-name',
        name: longName,
        kind: 'laptop',
        createdAt: DateTime.utc(2026, 12, 5),
        payload: {'laptop_id': '42', 'model_name': longName},
      ),
    );
    final submitted = jsonDecode(requests.last.body) as Map<String, dynamic>;

    expect(
      (submitted['name'] as String).runes.length,
      lessThanOrEqualTo(savedRecommendationNameMaxLength),
    );
    expect(saved.name, submitted['name']);
    expect(saved.payload['model_name'], longName);
  });

  test(
    'saving the same laptop twice returns the existing saved item',
    () async {
      final storage = <String, String>{};
      final repository = SavedBuildRepository(
        tokenProvider: () async => null,
        readPreference: (key) async => storage[key],
        writePreference: (key, value) async => storage[key] = value,
      );
      final first = await repository.save(
        SavedRecommendation(
          id: 'laptop-first',
          name: 'Laptop',
          kind: 'laptop',
          createdAt: DateTime.utc(2026, 12, 5),
          payload: {'laptop_id': '42'},
        ),
      );

      final duplicate = await repository.save(
        SavedRecommendation(
          id: 'laptop-second',
          name: 'Same laptop with another name',
          kind: 'laptop',
          createdAt: DateTime.utc(2026, 12, 6),
          payload: {'laptop_id': '42'},
        ),
      );

      expect(duplicate.id, first.id);
      expect(duplicate.name, first.name);
      expect((await repository.getAll()).map((item) => item.id), [first.id]);
    },
  );

  test('remote duplicate laptop is not posted again', () async {
    final requests = <http.Request>[];
    final repository = _repository(
      storage: {},
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode([
            {
              'id': '42',
              'name': 'Laptop',
              'kind': 'laptop',
              'payload': {'laptop_id': '12'},
              'created_at': '2026-12-05T12:00:00Z',
              'updated_at': '2026-12-05T12:00:00Z',
            },
          ]),
          200,
        );
      }),
    );

    final saved = await repository.save(
      SavedRecommendation(
        id: 'laptop-new',
        name: 'Laptop duplicate',
        kind: 'laptop',
        createdAt: DateTime.utc(2026, 12, 6),
        payload: {'laptop_id': '12'},
      ),
    );

    expect(saved.id, '42');
    expect(requests.map((request) => request.method), ['GET']);
  });

  test(
    'a laptop item and whole desktop build remain separate save entries',
    () async {
      final storage = <String, String>{};
      final repository = SavedBuildRepository(
        tokenProvider: () async => null,
        readPreference: (key) async => storage[key],
        writePreference: (key, value) async => storage[key] = value,
      );

      await repository.save(
        SavedRecommendation(
          id: 'desktop-first',
          name: 'Complete desktop build',
          kind: 'desktop',
          createdAt: DateTime.utc(2026, 12, 5),
          payload: {
            'complete': true,
            'product_ids': [12, 13],
          },
        ),
      );
      await repository.save(
        SavedRecommendation(
          id: 'laptop-standalone',
          name: 'Laptop',
          kind: 'laptop',
          createdAt: DateTime.utc(2026, 12, 5),
          payload: {'laptop_id': '12'},
        ),
      );

      expect(await repository.getAll(), hasLength(2));
    },
  );

  test('loads and deletes server recommendations with authorization', () async {
    final requests = <http.Request>[];
    final repository = _repository(
      storage: {},
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode([
              {
                'id': '7',
                'name': 'Laptop',
                'kind': 'laptop',
                'payload': {'laptop_id': 'victus'},
                'created_at': '2026-12-05T12:00:00Z',
                'updated_at': '2026-12-05T12:00:00Z',
              },
            ]),
            200,
          );
        }
        return http.Response('', 204);
      }),
    );

    final items = await repository.getAll();
    expect(items.single.id, '7');
    expect(items.single.kind, 'laptop');
    await repository.delete('7');

    expect(requests.last.method, 'DELETE');
    expect(requests.last.url.path, '/api/v1/builder/recommendations/7');
    expect(requests.last.headers['authorization'], 'Bearer firebase-token');
  });

  test('updates an existing server recommendation in place', () async {
    final requests = <http.Request>[];
    final repository = _repository(
      storage: {},
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'id': '42',
            'name': 'Updated desktop',
            'kind': 'desktop',
            'payload': {
              'product_ids': [1, 3],
            },
            'created_at': '2026-12-05T12:00:00Z',
            'updated_at': '2026-12-06T12:00:00Z',
          }),
          200,
        );
      }),
    );

    final updated = await repository.update(
      SavedRecommendation(
        id: '42',
        name: 'Updated desktop',
        kind: 'desktop',
        createdAt: DateTime.utc(2026, 12, 5),
        payload: {
          'product_ids': [1, 3],
        },
      ),
    );

    expect(updated.name, 'Updated desktop');
    expect(updated.payload['product_ids'], [1, 3]);
    expect(requests.single.method, 'PATCH');
    expect(requests.single.url.path, '/api/v1/builder/recommendations/42');
    expect(requests.single.headers['authorization'], 'Bearer firebase-token');
    expect(jsonDecode(requests.single.body)['payload']['product_ids'], [1, 3]);
  });

  test('updates a guest recommendation in the local cache', () async {
    final storage = <String, String>{};
    final repository = SavedBuildRepository(
      tokenProvider: () async => null,
      readPreference: (key) async => storage[key],
      writePreference: (key, value) async => storage[key] = value,
    );
    final original = SavedRecommendation(
      id: 'desktop-local',
      name: 'Local build',
      kind: 'desktop',
      createdAt: DateTime.utc(2026, 12, 5),
      payload: {
        'product_ids': [1, 2],
      },
    );
    await repository.save(original);

    await repository.update(
      SavedRecommendation(
        id: original.id,
        name: original.name,
        kind: original.kind,
        createdAt: original.createdAt,
        payload: {
          'product_ids': [1, 3],
        },
      ),
    );

    final updated = await repository.getAll();
    expect(updated.single.payload['product_ids'], [1, 3]);
  });
}
