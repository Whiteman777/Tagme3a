import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/features/finder/domain/entities/finder_request.dart';

void main() {
  group('FinderRequest', () {
    test('is invalid until a device and at least one usage are selected', () {
      const request = FinderRequest();
      expect(request.isValid, isFalse);

      expect(request.copyWith(device: FinderDevice.laptop).isValid, isFalse);
      expect(
        request.copyWith(usages: const [FinderUsage.gaming]).isValid,
        isFalse,
      );
      expect(
        request
            .copyWith(
              device: FinderDevice.laptop,
              usages: const [FinderUsage.gaming],
            )
            .isValid,
        isTrue,
      );
    });

    test('copyWith keeps untouched optional preferences', () {
      const request = FinderRequest(
        ram: '16 GB',
        brand: 'Lenovo',
        screen: '15 – 16 بوصة',
      );

      final updated = request.copyWith(budget: 45000);

      expect(updated.ram, '16 GB');
      expect(updated.brand, 'Lenovo');
      expect(updated.screen, '15 – 16 بوصة');
      expect(updated.budget, 45000);
    });

    test('copyWith can explicitly clear an optional preference', () {
      const request = FinderRequest(ram: '16 GB', brand: 'Lenovo');

      final updated = request.copyWith(ram: null, brand: null);

      expect(updated.ram, isNull);
      expect(updated.brand, isNull);
    });

    test('maps the most demanding usage to the backend use case', () {
      const request = FinderRequest(
        usages: [
          FinderUsage.daily,
          FinderUsage.programming,
          FinderUsage.videoEditing,
        ],
      );

      expect(request.primaryUseCase, FinderUseCase.editing);
    });

    test('falls back to student when nothing is selected', () {
      expect(const FinderRequest().primaryUseCase, FinderUseCase.student);
    });

    test('maps every finder usage onto a backend use case', () {
      const expected = {
        FinderUsage.gaming: FinderUseCase.gaming,
        FinderUsage.programming: FinderUseCase.engineering,
        FinderUsage.design: FinderUseCase.editing,
        FinderUsage.videoEditing: FinderUseCase.editing,
        FinderUsage.threeD: FinderUseCase.threeD,
        FinderUsage.office: FinderUseCase.student,
        FinderUsage.daily: FinderUseCase.student,
        FinderUsage.ai: FinderUseCase.engineering,
      };

      for (final entry in expected.entries) {
        expect(entry.key.useCase, entry.value);
      }
    });

    test('reads RAM and storage sizes from their labels', () {
      const request = FinderRequest(ram: '32 GB', storage: '1 TB SSD');

      expect(request.ramGb, 32);
      expect(request.storageGb, 1024);
    });

    test('maps Arabic graphics and screen preferences to backend values', () {
      const request = FinderRequest(gpu: 'رسوميات مدمجة', screen: '13–14 بوصة');

      expect(request.gpuPreferenceWireValue, 'integrated');
      expect(request.screenSizeWireValue, '13-14');
    });

    test('priority wire value follows the selected priority', () {
      const request = FinderRequest(
        priority: FinderPriority.maximumPerformance,
      );

      expect(request.priorityWireValue, 'maximum_performance');
    });
  });
}
