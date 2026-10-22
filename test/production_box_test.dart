import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/production/domain/entities/production_box.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';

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
  });
}
