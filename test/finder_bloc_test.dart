import 'package:flutter_test/flutter_test.dart' hide FinderResult;
import 'package:tagme3a/features/finder/domain/entities/finder_request.dart';
import 'package:tagme3a/features/finder/domain/entities/finder_result.dart';
import 'package:tagme3a/features/finder/domain/repositories/finder_repository.dart';
import 'package:tagme3a/features/finder/presentation/bloc/finder_bloc.dart';
import 'package:tagme3a/features/finder/presentation/bloc/finder_event.dart';
import 'package:tagme3a/features/finder/presentation/bloc/finder_state.dart';

class _FakeFinderRepository implements FinderRepository {
  _FakeFinderRepository({this.failure});

  final Object? failure;
  FinderRequest? lastRequest;

  @override
  Future<FinderResult> find(FinderRequest request) async {
    lastRequest = request;
    if (failure != null) throw failure!;
    return FinderResult(
      request: request,
      laptops: const [
        FinderLaptop(
          id: '1',
          name: 'Lenovo LOQ 15',
          brand: 'Lenovo',
          priceEgp: 55000,
          score: 88,
        ),
      ],
      fromBackend: true,
    );
  }
}

FinderState _editableState() => const FinderState();

void main() {
  group('FinderBloc', () {
    test('toggles usages and exposes a valid request', () async {
      final bloc = FinderBloc(repository: _FakeFinderRepository());
      addTearDown(bloc.close);

      bloc.add(const FinderDeviceChanged(FinderDevice.laptop));
      bloc.add(const FinderUsageToggled(FinderUsage.gaming));

      final state = await bloc.stream.firstWhere((s) => s.request.isValid);

      expect(state.request.device, FinderDevice.laptop);
      expect(state.request.usages, [FinderUsage.gaming]);
      expect(state.canSubmit, isTrue);

      bloc.add(const FinderUsageToggled(FinderUsage.gaming));
      final toggledOff = await bloc.stream.first;
      expect(toggledOff.request.usages, isEmpty);
    });

    test('switching device resets an incompatible priority', () async {
      final bloc = FinderBloc(repository: _FakeFinderRepository());
      addTearDown(bloc.close);

      bloc.add(const FinderDeviceChanged(FinderDevice.laptop));
      bloc.add(const FinderPriorityChanged(FinderPriority.batteryLife));

      final laptopState = await bloc.stream.firstWhere(
        (s) => s.request.priority == FinderPriority.batteryLife,
      );
      expect(laptopState.request.device, FinderDevice.laptop);

      bloc.add(const FinderDeviceChanged(FinderDevice.desktop));
      final desktopState = await bloc.stream.firstWhere(
        (s) => s.request.device == FinderDevice.desktop,
      );

      expect(desktopState.request.priority, FinderPriority.balanced);
    });

    test('submits and exposes backend results', () async {
      final repository = _FakeFinderRepository();
      final bloc = FinderBloc(repository: repository);
      addTearDown(bloc.close);

      bloc.add(const FinderDeviceChanged(FinderDevice.laptop));
      bloc.add(const FinderUsageToggled(FinderUsage.programming));
      await bloc.stream.firstWhere((s) => s.request.usages.isNotEmpty);

      bloc.add(const FinderSubmitted());
      final success = await bloc.stream.firstWhere(
        (s) => s.status == FinderStatus.success,
      );

      expect(success.result, isNotNull);
      expect(success.result!.laptops, hasLength(1));
      expect(success.result!.fromBackend, isTrue);
      expect(success.result!.laptops.first.name, 'Lenovo LOQ 15');
    });

    test('refuses to submit an incomplete request', () async {
      final repository = _FakeFinderRepository();
      final bloc = FinderBloc(repository: repository);
      addTearDown(bloc.close);

      bloc.add(const FinderSubmitted());
      final failure = await bloc.stream.firstWhere(
        (s) => s.status == FinderStatus.failure,
      );

      expect(failure.errorMessage, contains('نوع الجهاز'));
      expect(repository.lastRequest, isNull);
    });

    test('reports a failure when the repository throws', () async {
      final bloc = FinderBloc(
        repository: _FakeFinderRepository(failure: StateError('offline')),
      );
      addTearDown(bloc.close);

      bloc.add(const FinderDeviceChanged(FinderDevice.desktop));
      bloc.add(const FinderUsageToggled(FinderUsage.gaming));
      await bloc.stream.firstWhere((s) => s.request.isValid);

      bloc.add(const FinderSubmitted());
      final failure = await bloc.stream.firstWhere(
        (s) => s.status == FinderStatus.failure,
      );

      expect(failure.errorMessage, isNotNull);
      expect(failure.result, isNull);
    });

    test('reset returns to an empty draft', () async {
      final bloc = FinderBloc(repository: _FakeFinderRepository());
      addTearDown(bloc.close);

      bloc.add(const FinderDeviceChanged(FinderDevice.laptop));
      bloc.add(const FinderUsageToggled(FinderUsage.ai));
      await bloc.stream.firstWhere((s) => s.request.isValid);

      bloc.add(const FinderReset());
      final reset = await bloc.stream.firstWhere(
        (s) => s.request.device == null,
      );

      expect(reset.request.usages, isEmpty);
      expect(reset.status, FinderStatus.editing);
      expect(_editableState().request, reset.request);
    });

    test('priorities are device specific', () {
      expect(
        prioritiesFor(FinderDevice.laptop),
        contains(FinderPriority.portability),
      );
      expect(
        prioritiesFor(FinderDevice.desktop),
        isNot(contains(FinderPriority.portability)),
      );
      expect(
        prioritiesFor(FinderDevice.desktop),
        contains(FinderPriority.upgradeability),
      );
    });
  });
}
