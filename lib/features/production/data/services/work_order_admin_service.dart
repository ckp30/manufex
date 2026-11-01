import 'dart:async';

import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/domain/work_order_shortage.dart';
import 'package:uuid/uuid.dart';

/// Work orders created by admin and read by the production floor.
class WorkOrderAdminService {
  WorkOrderAdminService(
    this._orders, {
    ProductionBoxLocalService? boxes,
    SupabaseCrudSync? sync,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _boxes = boxes,
       _sync = sync,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final WorkOrderLocalService _orders;
  final ProductionBoxLocalService? _boxes;
  final SupabaseCrudSync? _sync;
  final Uuid _uuid;
  final DateTime Function() _clock;

  void _scheduleSync() {
    final sync = _sync;
    if (sync == null) return;
    unawaited(sync.sync());
  }

  List<WorkOrder> list() {
    final orders = _orders.getAll().map((item) => item.toEntity()).toList();
    orders.sort((a, b) => a.woNumber.compareTo(b.woNumber));
    return orders;
  }

  /// Work orders still short of their target after the scanned box counts.
  List<WorkOrderShortage> shortages() {
    return matchWorkOrderShortages(list(), (id) {
      final boxes = _boxes;
      if (boxes == null) return 0;
      return boxes.getAll().fold<int>(0, (sum, box) {
        return sum +
            MixLines.units(
              workOrderId: id,
              ownerId: box.workOrderId,
              contentCounter: box.contentCounter,
              mixLines: box.mixLines,
            );
      });
    });
  }

  Future<WorkOrder> create({
    required String woNumber,
    required String productName,
    required String barcode,
    required int targetQuantity,
  }) async {
    final fields = _checked(
      woNumber: woNumber,
      productName: productName,
      barcode: barcode,
      targetQuantity: targetQuantity,
    );
    final now = _clock();
    final model = WorkOrderModel(
      id: _uuid.v4(),
      woNumber: fields.number,
      productName: fields.product,
      barcode: fields.code,
      targetQuantity: targetQuantity,
      status: WorkOrderStatus.released,
      createdAt: now,
      updatedAt: now,
    );
    await _orders.put(model);
    _scheduleSync();
    return model.toEntity();
  }

  Future<WorkOrder> update({
    required String id,
    required String woNumber,
    required String productName,
    required String barcode,
    required int targetQuantity,
  }) async {
    final current = _orders.getById(id);
    if (current == null) {
      throw const CacheException('That work order no longer exists.');
    }
    final fields = _checked(
      woNumber: woNumber,
      productName: productName,
      barcode: barcode,
      targetQuantity: targetQuantity,
      exceptId: id,
    );
    final model = current.copyWith(
      woNumber: fields.number,
      productName: fields.product,
      barcode: fields.code,
      targetQuantity: targetQuantity,
      updatedAt: _clock(),
      syncStatus: SyncStatus.pending,
      clearLastSyncedAt: true,
    );
    await _orders.put(model);
    _scheduleSync();
    return model.toEntity();
  }

  Future<void> delete(String id) async {
    final service = _boxes;
    final blocking = service?.getAll().any((box) => _blocksDelete(box, id));
    if (blocking ?? false) {
      throw const CacheException(
        'This work order already has boxes on the production line.',
      );
    }
    final sync = _sync;
    if (sync != null) {
      final result = await sync.deleteNow(SupabaseTables.workOrders, id);
      if (result == RemoteWrite.failed) {
        throw const CacheException('The server rejected this delete.');
      }
    }
    if (service != null) {
      final empty = service.getAll().where((box) {
        return box.workOrderId == id &&
            box.currentStatus == ProductionBoxStatus.inProduction &&
            box.contentCounter == 0;
      });
      for (final box in empty) {
        await service.deleteById(box.id);
      }
    }
    await _orders.deleteById(id);
  }

  /// A filled or sealed box keeps the work order. An open box at 0 does not.
  bool _blocksDelete(ProductionBoxModel box, String id) {
    if (MixLines.units(
          workOrderId: id,
          ownerId: box.workOrderId,
          contentCounter: box.contentCounter,
          mixLines: box.mixLines,
        ) >
        0) {
      return true;
    }
    if (box.workOrderId != id) return false;
    final emptyOpen =
        box.currentStatus == ProductionBoxStatus.inProduction &&
        box.contentCounter == 0;
    return !emptyOpen;
  }

  ({String number, String product, String code}) _checked({
    required String woNumber,
    required String productName,
    required String barcode,
    required int targetQuantity,
    String? exceptId,
  }) {
    final number = woNumber.trim();
    final product = productName.trim();
    final code = barcode.trim();
    if (number.isEmpty) {
      throw const CacheException('Work order number is required.');
    }
    if (product.isEmpty) {
      throw const CacheException('Product name is required.');
    }
    if (code.isEmpty) {
      throw const CacheException('Barcode is required.');
    }
    if (targetQuantity <= 0) {
      throw const CacheException('Target must be at least 1.');
    }
    final byNumber = _orders.findByNumber(number);
    if (byNumber != null && byNumber.id != exceptId) {
      throw const CacheException('That work order number is already used.');
    }
    final byBarcode = _orders.findByBarcode(code);
    if (byBarcode != null && byBarcode.id != exceptId) {
      throw const CacheException('That barcode is already used.');
    }
    return (number: number, product: product, code: code);
  }
}
