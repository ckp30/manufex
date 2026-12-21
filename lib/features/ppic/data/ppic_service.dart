import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_calculator.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/bom_snapshot.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/ppic/domain/ppic_models.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/sales/data/sales_order_service.dart';
import 'package:manufex/features/sales/domain/sales_order.dart';
import 'package:uuid/uuid.dart';

class PpicService {
  PpicService({
    required SopJsonStore store,
    required BomDirectory bomDirectory,
    required WorkOrderLocalService workOrders,
    required SalesOrderService salesOrders,
    required AuditLogService audit,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _store = store,
       _bomDirectory = bomDirectory,
       _workOrders = workOrders,
       _salesOrders = salesOrders,
       _audit = audit,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final SopJsonStore _store;
  final BomDirectory _bomDirectory;
  final WorkOrderLocalService _workOrders;
  final SalesOrderService _salesOrders;
  final AuditLogService _audit;
  final Uuid _uuid;
  final DateTime Function() _clock;

  List<SalesOrder> pendingDemand() =>
      _salesOrders.list(status: SalesOrderStatus.pendingPlanning);

  List<PurchaseRequisition> purchaseRequisitions() {
    final rows = _store
        .readAll(SopStoreKeys.purchaseRequisitions)
        .map(PurchaseRequisition.fromJson)
        .toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }

  WorkOrderPlan? planFor(String workOrderId) {
    for (final row in _store.readAll(SopStoreKeys.workOrderPlans)) {
      final plan = WorkOrderPlan.fromJson(row);
      if (plan.workOrderId == workOrderId) return plan;
    }
    return null;
  }

  MrpRunResult runMrp({
    required String productName,
    required int orderQty,
    String? catalogProductId,
  }) {
    if (orderQty <= 0) {
      throw const CacheException('Order quantity must be at least 1.');
    }
    final name = productName.trim();
    if (name.isEmpty) {
      throw const CacheException('Product name is required.');
    }
    final snapshot = _bomDirectory.snapshot();
    final byName = _itemByName(snapshot, name);
    final byCatalog = catalogProductId == null || catalogProductId.isEmpty
        ? null
        : _itemByCatalogId(snapshot, catalogProductId);
    final parent = byName ?? byCatalog;
    var recipe = parent == null ? null : snapshot.activeFor(parent.id);
    if (recipe == null &&
        catalogProductId != null &&
        catalogProductId.isNotEmpty) {
      for (final bom in snapshot.boms) {
        if (bom.parentCatalogId == catalogProductId &&
            bom.status == BomStatus.active) {
          if (recipe == null || bom.updatedAt.isAfter(recipe.updatedAt)) {
            recipe = bom;
          }
        }
      }
    }
    if (recipe == null && parent != null) {
      recipe = snapshot.activeFor(parent.id);
    }
    if (parent == null && recipe == null) {
      throw CacheException(
        'Produk "$name" tidak ditemukan di master item/BOM. '
        'Pastikan item/BOM aktif ada dan namanya sama, atau pilih produk katalog yang sudah punya BOM aktif.',
      );
    }
    if (recipe == null) {
      throw CacheException(
        'BOM aktif untuk "$name" tidak ditemukan. '
        'MRP tidak bisa menghitung kebutuhan bahan.',
      );
    }
    final orderQuantity =
        ScaledQuantity.tryParse('$orderQty') ?? ScaledQuantity.zero;
    final result = BomCalculator.run(
      recipe: recipe,
      orderQuantity: orderQuantity,
      orderUomId: recipe.orderUomId.isNotEmpty
          ? recipe.orderUomId
          : recipe.baseUomId,
      snapshot: snapshot,
    );
    final lines = <MrpLineNeed>[
      for (final need in result.needs)
        MrpLineNeed(
          itemName: need.name,
          requiredQty: _asDouble(need.quantity),
          onHand: _asDouble(snapshot.item(need.itemId)?.stock),
          onOrder: _onOrderQty(need.name),
          unit: need.uomCode,
        ),
    ];
    return MrpRunResult(productName: name, orderQty: orderQty, lines: lines);
  }

  Future<List<PurchaseRequisition>> createPrsFromMrp({
    required MrpRunResult mrp,
    String? sourceSoId,
  }) async {
    final created = <PurchaseRequisition>[];
    final now = _clock();
    for (final line in mrp.shortages) {
      final pr = PurchaseRequisition(
        id: _uuid.v4(),
        prNumber:
            'PR-${now.millisecondsSinceEpoch % 1000000}-${created.length}',
        itemName: line.itemName,
        quantity: line.shortfall,
        unit: line.unit,
        sourceSoId: sourceSoId,
        status: PurchaseRequisitionStatus.open,
        createdAt: now,
      );
      await _store.upsert(
        SopStoreKeys.purchaseRequisitions,
        pr.toJson(),
        idField: 'id',
      );
      created.add(pr);
    }
    if (created.isNotEmpty) {
      await _audit.record(
        action: 'pr.create_batch',
        entityType: 'purchase_requisition',
        entityId: created.first.id,
        actorRole: 'ppic',
        summary: 'Created ${created.length} PR(s) for ${mrp.productName}',
      );
    }
    return created;
  }

  Future<WorkOrderModel> createWorkOrder({
    required String productName,
    required int targetQuantity,
    required String barcode,
    String? woNumber,
    String lineName = 'Line-1',
    DateTime? targetStart,
    DateTime? targetEnd,
    String? salesOrderId,
  }) async {
    final product = productName.trim();
    if (product.isEmpty) {
      throw const CacheException('Product name is required.');
    }
    if (targetQuantity <= 0) {
      throw const CacheException('Target quantity must be at least 1.');
    }
    final now = _clock();
    final id = _uuid.v4();
    final customNumber = woNumber?.trim() ?? '';
    final number = customNumber.isEmpty
        ? 'WO-${now.millisecondsSinceEpoch % 1000000}'
        : customNumber;
    final code = barcode.trim().isEmpty ? product : barcode.trim();
    if (_workOrders.findByNumber(number) != null) {
      throw const CacheException('That work order number is already used.');
    }
    if (_workOrders.findByBarcode(code) != null) {
      throw const CacheException('That barcode is already used.');
    }
    final model = WorkOrderModel(
      id: id,
      woNumber: number,
      productName: product,
      barcode: code,
      targetQuantity: targetQuantity,
      status: WorkOrderStatus.pendingPlanning,
      createdAt: now,
      updatedAt: now,
    );
    await _workOrders.put(model);
    final plan = WorkOrderPlan(
      workOrderId: id,
      lineName: lineName,
      targetStart: targetStart,
      targetEnd: targetEnd,
      salesOrderId: salesOrderId,
    );
    await _store.upsert(
      SopStoreKeys.workOrderPlans,
      plan.toJson(),
      idField: 'work_order_id',
    );
    return model;
  }

  Future<WorkOrderModel> releaseWorkOrder(String workOrderId) async {
    final current = _workOrders.getById(workOrderId);
    if (current == null) {
      throw const NotFoundException('Work order not found.');
    }
    if (current.status == WorkOrderStatus.closed) {
      throw const CacheException('Closed work orders cannot be released.');
    }
    final updated = current.copyWith(
      status: WorkOrderStatus.released,
      updatedAt: _clock(),
      syncStatus: SyncStatus.pending,
      clearLastSyncedAt: true,
    );
    await _workOrders.put(updated);
    final plan = planFor(workOrderId);
    if (plan?.salesOrderId != null) {
      final planned =
          plan!.targetStart ??
          plan.targetEnd ??
          _clock().add(const Duration(days: 1));
      await _salesOrders.markPlanned(plan.salesOrderId!, planned);
    }
    await _audit.record(
      action: 'wo.release',
      entityType: 'work_order',
      entityId: workOrderId,
      actorRole: 'ppic',
      summary: 'Released ${updated.woNumber}',
    );
    return updated;
  }

  List<WorkOrderModel> planningQueue() {
    return _workOrders
        .getAll()
        .where(
          (order) =>
              order.status == WorkOrderStatus.pendingPlanning ||
              order.status == WorkOrderStatus.open,
        )
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  List<WorkOrderModel> releasedOrders() {
    return _workOrders
        .getAll()
        .where((order) => order.status == WorkOrderStatus.released)
        .toList();
  }

  InventoryItem? _itemByName(BomSnapshot snapshot, String productName) {
    final key = productName.trim().toLowerCase();
    for (final item in snapshot.items.values) {
      if (item.name.toLowerCase() == key) return item;
    }
    for (final item in snapshot.items.values) {
      if (item.code.toLowerCase() == key) return item;
    }
    return null;
  }

  InventoryItem? _itemByCatalogId(
    BomSnapshot snapshot,
    String catalogProductId,
  ) {
    for (final bom in snapshot.boms) {
      if (bom.parentCatalogId == catalogProductId &&
          bom.status == BomStatus.active) {
        final parent = snapshot.item(bom.parentItemId);
        if (parent != null) return parent;
      }
    }
    return null;
  }

  double _onOrderQty(String itemName) {
    final key = itemName.toLowerCase();
    var total = 0.0;
    for (final pr in purchaseRequisitions()) {
      if (pr.status == PurchaseRequisitionStatus.closed) continue;
      if (pr.itemName.toLowerCase() != key) continue;
      total += pr.quantity;
    }
    return total;
  }

  double _asDouble(ScaledQuantity? value) {
    if (value == null) return 0;
    return double.tryParse(value.format()) ?? 0;
  }
}
