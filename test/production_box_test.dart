import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/production/domain/entities/production_box.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/rules/production_box_rules.dart';

void main() {
  final now = DateTime.utc(2026, 10, 11);

  ProductionBox box({int counter = 8, int capacity = 10}) {
    return ProductionBox(
      id: 'box-1',
      boxNumber: 'B-001',
      uniqueCode: 'MFX-B-001',
      qrData: 'MFX|WO1|B-001',
      workOrderId: 'wo-1',
      packagingTypeId: 'pkg-1',
      maxCapacity: capacity,
      contentCounter: counter,
      currentStatus: ProductionBoxStatus.inProduction,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('accepts items until packaging max capacity', () {
    expect(box().canAccept(2), isTrue);
    expect(box().canAccept(3), isFalse);
    expect(box(counter: 10).isAtCapacity, isTrue);
    expect(box().remainingCapacity, 2);
  });

  test('status storage values match floor labels', () {
    expect(ProductionBoxStatus.inProduction.storageValue, 'In-Production');
    expect(ProductionBoxStatus.inTransit.storageValue, 'In-Transit');
    expect(ProductionBoxStatus.completed.storageValue, 'Completed');
    expect(ProductionBoxStatus.locked.storageValue, 'Locked');
    expect(ProductionBoxStatus.qcPassed.storageValue, 'QC-Passed');
    expect(ProductionBoxStatus.observation.storageValue, 'Observation');
    expect(ProductionBoxStatus.dispositioned.storageValue, 'Dispositioned');
  });

  test(
    'observation/dispositioned statuses are not receivable by warehouse',
    () {
      expect(ProductionBoxStatus.observation.isReceivableByWarehouse, isFalse);
      expect(
        ProductionBoxStatus.dispositioned.isReceivableByWarehouse,
        isFalse,
      );
      expect(ProductionBoxStatus.locked.isReceivableByWarehouse, isFalse);
      expect(ProductionBoxStatus.qcPassed.isReceivableByWarehouse, isTrue);
    },
  );

  test('observation rules allow in-transit to observation and disposition only from observation', () {
    expect(
      () => ProductionBoxRules.ensureCanObserve(ProductionBoxStatus.inTransit),
      returnsNormally,
    );
    expect(
      () => ProductionBoxRules.ensureCanObserve(ProductionBoxStatus.locked),
      throwsA(isA<CacheException>()),
    );
    expect(
      () =>
          ProductionBoxRules.ensureCanDispose(ProductionBoxStatus.observation),
      returnsNormally,
    );
    expect(
      () => ProductionBoxRules.ensureCanDispose(ProductionBoxStatus.inTransit),
      throwsA(isA<CacheException>()),
    );
  });
}
