import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';

void main() {
  test('reject scans sync box packing and repair stage to Supabase', () {
    final scan = RejectScanModel(
      id: 'scan-1',
      barcode: 'BC-1',
      workOrderId: 'wo-1',
      productName: 'Widget',
      boxNumber: 'RB-001',
      qrData: 'RB|wo-1|RB-001',
      stage: RepairStage.repairing,
      createdAt: DateTime.utc(2026, 10, 29, 8),
      updatedAt: DateTime.utc(2026, 10, 29, 9),
      syncStatus: SyncStatus.pending,
    );

    expect(scan.toSyncJson(), {
      'id': 'scan-1',
      'barcode': 'BC-1',
      'work_order_id': 'wo-1',
      'product_name': 'Widget',
      'box_number': 'RB-001',
      'qr_data': 'RB|wo-1|RB-001',
      'stage': 'repairing',
      'created_at': '2026-10-29T08:00:00.000Z',
      'updated_at': '2026-10-29T09:00:00.000Z',
    });
  });
}
