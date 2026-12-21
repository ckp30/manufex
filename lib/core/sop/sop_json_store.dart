import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight local-first JSON list store for SOP modules (v1).
class SopJsonStore {
  SopJsonStore(this._prefs);

  final SharedPreferences _prefs;

  List<Map<String, dynamic>> readAll(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return <Map<String, dynamic>>[];
    return <Map<String, dynamic>>[
      for (final row in decoded)
        if (row is Map) Map<String, dynamic>.from(row),
    ];
  }

  Future<void> writeAll(String key, List<Map<String, dynamic>> rows) async {
    await _prefs.setString(key, jsonEncode(rows));
  }

  Future<void> upsert(
    String key,
    Map<String, dynamic> row, {
    required String idField,
  }) async {
    final id = row[idField]?.toString();
    if (id == null || id.isEmpty) {
      throw ArgumentError('Missing $idField');
    }
    final rows = readAll(key);
    final index = rows.indexWhere((item) => item[idField]?.toString() == id);
    if (index >= 0) {
      rows[index] = row;
    } else {
      rows.add(row);
    }
    await writeAll(key, rows);
  }

  Future<void> remove(String key, String id, {String idField = 'id'}) async {
    final rows = readAll(key)
      ..removeWhere((item) => item[idField]?.toString() == id);
    await writeAll(key, rows);
  }
}

abstract final class SopStoreKeys {
  static const salesOrders = 'sop_sales_orders';
  static const purchaseRequisitions = 'sop_purchase_requisitions';
  static const materialIssues = 'sop_material_issues';
  static const downtimeEvents = 'sop_downtime_events';
  static const scrapEvents = 'sop_scrap_events';
  static const replenishments = 'sop_replenishments';
  static const qcInspections = 'sop_qc_inspections';
  static const qcObservations = 'sop_qc_observations';
  static const repackTasks = 'sop_repack_tasks';
  static const warehouseLocations = 'sop_warehouse_locations';
  static const putaways = 'sop_putaways';
  static const pickLists = 'sop_pick_lists';
  static const deliveryOrders = 'sop_delivery_orders';
  static const auditLogs = 'sop_audit_logs';
  static const buyers = 'sop_buyers';
  static const workOrderPlans = 'sop_work_order_plans';
}
