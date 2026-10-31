import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/dashboard/domain/production_tracking_builder.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Loads a tenant-wide production tracking snapshot from Supabase.
///
/// Shared by the floor dashboard and Studio analytics so both surfaces use the
/// same builder over the same remote rows.
class ProductionTrackingRemote {
  ProductionTrackingRemote(this._client, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final SupabaseClient Function() _client;
  final DateTime Function() _clock;

  Future<ProductionTrackingSnapshot> fetch(String accountId) async {
    final client = _client();
    final results = await Future.wait([
      client
          .from('work_orders')
          .select(
            'id, wo_code, product_name, target_quantity, status, created_at',
          )
          .eq('subscription_account_id', accountId),
      client
          .from('production_boxes')
          .select(
            'id, work_order_code, current_counter, box_number, status, updated_at',
          )
          .eq('subscription_account_id', accountId),
      client
          .from('reject_scans')
          .select('box_number, qr_data, stage')
          .eq('subscription_account_id', accountId),
      client
          .from('warehouse_receipts')
          .select('received_quantity')
          .eq('subscription_account_id', accountId),
    ]);

    final orderRows = _maps(results[0]);
    final boxRows = _maps(results[1]);
    final rejectRows = _maps(results[2]);
    final receiptRows = _maps(results[3]);

    final productByCode = <String, String>{
      for (final row in orderRows)
        row['wo_code'] as String: row['product_name'] as String? ?? '—',
    };

    return buildProductionTrackingSnapshot(
      now: _clock(),
      orders: [
        for (final row in orderRows)
          TrackingOrderInput(
            id: row['id'] as String,
            orderKey: row['wo_code'] as String,
            woNumber: row['wo_code'] as String,
            productName: row['product_name'] as String? ?? '—',
            targetQuantity: _asInt(row['target_quantity']) ?? 0,
            status: workOrderStatusFromStorage(row['status'] as String?),
            createdAt: _asTime(row['created_at']) ?? DateTime.now().toUtc(),
          ),
      ],
      boxes: [
        for (final row in boxRows)
          if (productionBoxStatusFromStorage(row['status'] as String?) != null)
            TrackingBoxInput(
              id: row['id'] as String,
              orderKey: row['work_order_code'] as String,
              woNumber: row['work_order_code'] as String,
              productName:
                  productByCode[row['work_order_code'] as String] ?? '—',
              boxNumber:
                  '${_asInt(row['box_number']) ?? row['box_number'] ?? ''}',
              quantity: _asInt(row['current_counter']) ?? 0,
              status:
                  productionBoxStatusFromStorage(row['status'] as String?) ??
                  ProductionBoxStatus.inTransit,
              updatedAt: _asTime(row['updated_at']) ?? DateTime.now().toUtc(),
            ),
      ],
      rejects: [
        for (final row in rejectRows)
          TrackingRejectInput(
            boxNumber: row['box_number'] as String?,
            qrData: row['qr_data'] as String?,
            stage: RepairStage.fromStorage(row['stage'] as String?),
          ),
      ],
      warehouseReceivedUnits: receiptRows.fold<int>(
        0,
        (sum, row) => sum + (_asInt(row['received_quantity']) ?? 0),
      ),
    );
  }
}

List<Map<String, dynamic>> _maps(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final row in raw)
      if (row is Map) Map<String, dynamic>.from(row),
  ];
}

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime? _asTime(Object? value) {
  if (value is DateTime) return value.toUtc();
  if (value is String) return DateTime.tryParse(value)?.toUtc();
  return null;
}
