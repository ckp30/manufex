import 'package:flutter/foundation.dart';
import 'package:manufex/core/supabase/remote_table_api.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/production_codes.dart';

/// Copies Supabase master data into the floor Hive boxes on a fresh install.
///
/// An existing packaging catalog means this device already has floor data, so
/// a later empty work-order box is left alone.
class ProductionFloorSeed {
  ProductionFloorSeed({
    required WorkOrderLocalService workOrders,
    required PackagingTypeLocalService packagingTypes,
    required ProductionBoxLocalService boxes,
    required RemoteTableApi remote,
    required bool Function() isReady,
  }) : _workOrders = workOrders,
       _packagingTypes = packagingTypes,
       _boxes = boxes,
       _remote = remote,
       _isReady = isReady;

  final WorkOrderLocalService _workOrders;
  final PackagingTypeLocalService _packagingTypes;
  final ProductionBoxLocalService _boxes;
  final RemoteTableApi _remote;
  final bool Function() _isReady;

  Future<void> applyIfEmpty() async {
    if (_packagingTypes.getAll().isNotEmpty || !_isReady()) return;
    try {
      final packagingRows = await _remote.fetchAll(
        SupabaseTables.packagingTypes,
      );
      if (packagingRows.isEmpty) return;
      final orderRows = await _remote.fetchAll(SupabaseTables.workOrders);
      final boxRows = await _remote.fetchAll(SupabaseTables.productionBoxes);
      await _write(
        packagingRows: packagingRows,
        orderRows: orderRows,
        boxRows: boxRows,
      );
    } catch (error, stackTrace) {
      debugPrint('Production floor seed skipped: $error\n$stackTrace');
    }
  }

  Future<void> _write({
    required List<Map<String, dynamic>> packagingRows,
    required List<Map<String, dynamic>> orderRows,
    required List<Map<String, dynamic>> boxRows,
  }) async {
    final packagingByName = <String, PackagingTypeModel>{};
    for (final row in packagingRows) {
      final model = _packaging(row);
      packagingByName[model.name] = model;
      await _packagingTypes.put(model);
    }

    final ordersByCode = <String, WorkOrderModel>{};
    for (final row in orderRows) {
      final code = row['wo_code'] as String;
      final related = [
        for (final box in boxRows)
          if (box['work_order_code'] == code) box,
      ];
      final packagingId = _packagingIdFor(related, packagingByName);
      final model = _workOrder(row, related, packagingId);
      ordersByCode[code] = model;
      await _workOrders.put(model);
    }

    for (final row in boxRows) {
      final order = ordersByCode[row['work_order_code']];
      final packaging = packagingByName[row['packaging_name']];
      if (order == null || packaging == null) continue;
      await _boxes.put(_box(row, order.id, packaging.id));
    }
  }

  PackagingTypeModel _packaging(Map<String, dynamic> row) {
    final updatedAt = _time(row['updated_at']);
    final name = row['name'] as String;
    final code = (row['code'] as String?)?.trim();
    return PackagingTypeModel(
      id: row['id'] as String,
      code: code == null || code.isEmpty ? _codeFromName(name) : code,
      name: name,
      maxCapacity: _int(row['max_capacity']),
      createdAt: updatedAt,
      updatedAt: updatedAt,
    );
  }

  WorkOrderModel _workOrder(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> boxes,
    String? packagingTypeId,
  ) {
    final updatedAt = _time(row['updated_at']);
    final active = row['is_active'] != false;
    final target = _target(row, boxes);
    final produced = boxes.fold<int>(
      0,
      (sum, box) => sum + _int(box['current_counter']),
    );
    final filling = boxes.any((box) {
      return box['status'] != 'Completed' &&
          _int(box['current_counter']) < _int(box['max_capacity']);
    });
    final WorkOrderStatus status;
    if (!active || (target > 0 && produced >= target)) {
      status = WorkOrderStatus.closed;
    } else if (filling || boxes.isNotEmpty) {
      status = WorkOrderStatus.inProgress;
    } else {
      status = WorkOrderStatus.released;
    }
    final barcode = (row['barcode'] as String?)?.trim() ?? '';
    return WorkOrderModel(
      id: row['id'] as String,
      woNumber: row['wo_code'] as String,
      productName: row['product_name'] as String,
      barcode: barcode,
      targetQuantity: target,
      packagingTypeId: packagingTypeId,
      status: status,
      createdAt: updatedAt,
      updatedAt: updatedAt,
      syncStatus: SyncStatus.synced,
      lastSyncedAt: updatedAt,
    );
  }

  ProductionBoxModel _box(
    Map<String, dynamic> row,
    String workOrderId,
    String packagingTypeId,
  ) {
    final updatedAt = _time(row['updated_at']);
    final counter = _int(row['current_counter']);
    final capacity = _int(row['max_capacity']);
    final remoteStatus = row['status'] as String;
    final ProductionBoxStatus status;
    if (remoteStatus == 'Completed') {
      status = ProductionBoxStatus.completed;
    } else if (counter < capacity) {
      status = ProductionBoxStatus.inProduction;
    } else {
      status = ProductionBoxStatus.inTransit;
    }
    final number = ProductionCodes.boxNumber(_int(row['box_number']));
    final code = row['unique_code'] as String;
    return ProductionBoxModel(
      id: row['id'] as String,
      boxNumber: number,
      uniqueCode: code,
      qrData: code,
      workOrderId: workOrderId,
      packagingTypeId: packagingTypeId,
      maxCapacity: capacity,
      contentCounter: counter,
      currentStatus: status,
      createdAt: updatedAt,
      updatedAt: updatedAt,
      inTransitAt: status == ProductionBoxStatus.inTransit ? updatedAt : null,
      completedAt: status == ProductionBoxStatus.completed ? updatedAt : null,
      syncStatus: SyncStatus.synced,
      lastSyncedAt: updatedAt,
    );
  }

  String? _packagingIdFor(
    List<Map<String, dynamic>> boxes,
    Map<String, PackagingTypeModel> packagingByName,
  ) {
    for (final box in boxes) {
      final match = packagingByName[box['packaging_name']];
      if (match != null) return match.id;
    }
    return null;
  }

  int _target(Map<String, dynamic> row, List<Map<String, dynamic>> boxes) {
    final explicit = _intOrNull(row['target_quantity']);
    if (explicit != null && explicit > 0) return explicit;
    final fromBoxes = boxes.fold<int>(
      0,
      (sum, box) => sum + _int(box['max_capacity']),
    );
    return fromBoxes;
  }

  String _codeFromName(String name) {
    final slug = name
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.isEmpty) return 'PKG';
    return slug.length > 16 ? slug.substring(0, 16) : slug;
  }

  int _int(Object? value) {
    final parsed = _intOrNull(value);
    if (parsed == null) {
      throw FormatException('Expected a number, got $value');
    }
    return parsed;
  }

  int? _intOrNull(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  DateTime _time(Object? value) {
    if (value is DateTime) return value.toUtc();
    if (value is String) return DateTime.parse(value).toUtc();
    throw FormatException('Expected a timestamp, got $value');
  }
}
