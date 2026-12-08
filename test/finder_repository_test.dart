import 'package:flutter_test/flutter_test.dart' hide FinderResult;
import 'package:tagme3a/features/builder/data/datasources/builder_data_source.dart';
import 'package:tagme3a/features/builder/data/repositories/builder_repository_impl.dart';
import 'package:tagme3a/features/finder/data/repositories/finder_repository_impl.dart';
import 'package:tagme3a/features/finder/data/services/finder_api_client.dart';
import 'package:tagme3a/features/finder/domain/entities/finder_request.dart';
import 'package:tagme3a/features/finder/domain/entities/finder_result.dart';
import 'package:tagme3a/features/laptops/data/datasources/laptops_data_source.dart';
import 'package:tagme3a/features/laptops/data/repositories/laptops_repository_impl.dart';

class _StubApiClient extends FinderApiClient {
  _StubApiClient({this.result, this.error})
    : super(baseUrl: 'http://test.local');

  final FinderResult? result;
  final Object? error;

  @override
  Future<FinderResult> recommend(FinderRequest request) async {
    if (error != null) throw error!;
    return result!;
  }
}

FinderRepositoryImpl _repositoryWith(FinderApiClient apiClient) {
  return FinderRepositoryImpl(
    apiClient: apiClient,
    laptopsRepository: LaptopsRepositoryImpl(LaptopsMockDataSource()),
    builderRepository: BuilderRepositoryImpl(BuilderMockDataSource()),
  );
}

const _laptopRequest = FinderRequest(
  budget: 60000,
  device: FinderDevice.laptop,
  usages: [FinderUsage.gaming],
);

const _desktopRequest = FinderRequest(
  budget: 80000,
  device: FinderDevice.desktop,
  usages: [FinderUsage.gaming],
);

void main() {
  group('FinderRepositoryImpl', () {
    test('returns backend results untouched when the API answers', () async {
      const remote = FinderResult(
        request: _laptopRequest,
        laptops: [
          FinderLaptop(
            id: '9',
            name: 'ASUS TUF A15',
            brand: 'ASUS',
            priceEgp: 58000,
            score: 86,
          ),
        ],
        fromBackend: true,
      );
      final repository = _repositoryWith(_StubApiClient(result: remote));

      final result = await repository.find(_laptopRequest);

      expect(result, same(remote));
      expect(result.fromBackend, isTrue);
    });

    test('keeps an empty backend answer instead of faking results', () async {
      const remote = FinderResult(request: _laptopRequest, fromBackend: true);
      final repository = _repositoryWith(_StubApiClient(result: remote));

      final result = await repository.find(_laptopRequest);

      expect(result.isEmpty, isTrue);
      expect(result.fromBackend, isTrue);
    });

    test('falls back to local laptops when the API is unreachable', () async {
      final repository = _repositoryWith(
        _StubApiClient(error: StateError('connection refused')),
      );

      final result = await repository.find(_laptopRequest);

      expect(result.fromBackend, isFalse);
      expect(result.laptops, isNotEmpty);
      expect(result.notice, isNotNull);
      expect(result.laptops.length, lessThanOrEqualTo(3));
    });

    test('local laptop fallback matches the exact storage capacity', () async {
      final repository = _repositoryWith(
        _StubApiClient(error: StateError('connection refused')),
      );
      final request = _laptopRequest.copyWith(storage: '512 GB SSD');

      final result = await repository.find(request);

      expect(result.laptops, isNotEmpty);
      expect(
        result.laptops.every((laptop) => laptop.specs.last.contains('512')),
        isTrue,
      );
    });

    test(
      'local fallback does not claim unsupported laptop priorities',
      () async {
        final repository = _repositoryWith(
          _StubApiClient(error: StateError('connection refused')),
        );
        final request = _laptopRequest.copyWith(
          priority: FinderPriority.portability,
        );

        final result = await repository.find(request);

        expect(result.laptops, isEmpty);
        expect(result.notice, contains('بيانات الوزن أو البطارية'));
      },
    );

    test(
      'falls back to a local desktop build when the API is unreachable',
      () async {
        final repository = _repositoryWith(
          _StubApiClient(error: StateError('connection refused')),
        );

        final result = await repository.find(_desktopRequest);

        expect(result.fromBackend, isFalse);
        expect(result.builds, isNotEmpty);
        final build = result.builds.first;
        expect(build.components, isNotEmpty);
        expect(build.totalEgp, greaterThan(0));
        expect(build.estimatedLoadW, isNotNull);
        expect(build.recommendedPsuW, isNotNull);
      },
    );
  });
}
