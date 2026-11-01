import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/catalog/data/datasources/catalog_product_local_service.dart';
import 'package:manufex/features/catalog/data/models/catalog_product_model.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/packaging_type_model.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/sales/domain/sales_order.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Offline-friendly dummy data for SOP trial-and-error on a fresh device.
///
/// Seeds packaging/WO/boxes, catalog, inventory+BOM, buyers/SO/PR, warehouse
/// locations, and sample floor/QC events. Skipped when
/// [AppConstants.suppressDemoSeedKey] is set or when already applied.
class SopTrialSeed {
  SopTrialSeed({
    required SharedPreferences preferences,
    required SopJsonStore store,
    required WorkOrderLocalService workOrders,
    required PackagingTypeLocalService packagingTypes,
    required ProductionBoxLocalService boxes,
    required CatalogProductLocalService products,
    required BomDirectory bomDirectory,
    DateTime Function()? clock,
  }) : _prefs = preferences,
       _store = store,
       _workOrders = workOrders,
       _packagingTypes = packagingTypes,
       _boxes = boxes,
       _products = products,
       _bom = bomDirectory,
       _clock = clock ?? DateTime.now;

  static const appliedKey = 'sop_trial_seed_v1';

  final SharedPreferences _prefs;
  final SopJsonStore _store;
  final WorkOrderLocalService _workOrders;
  final PackagingTypeLocalService _packagingTypes;
  final ProductionBoxLocalService _boxes;
  final CatalogProductLocalService _products;
  final BomDirectory _bom;
  final DateTime Function() _clock;

  Future<void> applyIfEmpty() async {
    if (_prefs.getBool(AppConstants.suppressDemoSeedKey) ?? false) return;
    if (_prefs.getBool(appliedKey) ?? false) return;
    try {
      await _seedFloor();
      await _seedCatalog();
      await _seedInventoryAndBom();
      await _seedSopDocuments();
      await _prefs.setBool(appliedKey, true);
    } catch (error, stackTrace) {
      debugPrint('SOP trial seed skipped: $error\n$stackTrace');
    }
  }

  /// Wipes local floor/SOP trial data and reloads the dummy dataset.
  Future<void> reload() async {
    await _prefs.remove(AppConstants.suppressDemoSeedKey);
    await _prefs.remove(appliedKey);
    await Future.wait([
      _workOrders.clear(),
      _packagingTypes.clear(),
      _boxes.clear(),
      _products.clear(),
      Hive.box<InventoryItemModel>(HiveBoxes.inventoryItems).clear(),
      Hive.box<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials).clear(),
    ]);
    for (final key in const [
      SopStoreKeys.salesOrders,
      SopStoreKeys.purchaseRequisitions,
      SopStoreKeys.materialIssues,
      SopStoreKeys.downtimeEvents,
      SopStoreKeys.scrapEvents,
      SopStoreKeys.qcInspections,
      SopStoreKeys.warehouseLocations,
      SopStoreKeys.putaways,
      SopStoreKeys.pickLists,
      SopStoreKeys.deliveryOrders,
      SopStoreKeys.auditLogs,
      SopStoreKeys.buyers,
      SopStoreKeys.workOrderPlans,
    ]) {
      await _store.writeAll(key, const []);
    }
    await applyIfEmpty();
  }

  Future<void> _seedFloor() async {
    if (_packagingTypes.getAll().isNotEmpty) return;
    final now = _clock().toUtc();
    const pkgId = 'pkg-trial-12';
    const mixId = 'pkg-trial-mix';
    await _packagingTypes.put(
      PackagingTypeModel(
        id: pkgId,
        code: 'PKG-12',
        name: '12 pcs',
        maxCapacity: 12,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await _packagingTypes.put(
      PackagingTypeModel(
        id: mixId,
        code: 'PKG-MIX',
        name: 'Mix Box',
        maxCapacity: 12,
        createdAt: now,
        updatedAt: now,
      ),
    );

    const woReleased = 'wo-trial-released';
    const woRunning = 'wo-trial-running';
    const woPending = 'wo-trial-pending';
    const woClosed = 'wo-trial-closed';

    Future<void> putWo({
      required String id,
      required String number,
      required String product,
      required String barcode,
      required int target,
      required WorkOrderStatus status,
    }) {
      return _workOrders.put(
        WorkOrderModel(
          id: id,
          woNumber: number,
          productName: product,
          barcode: barcode,
          targetQuantity: target,
          packagingTypeId: pkgId,
          status: status,
          createdAt: now.subtract(const Duration(days: 2)),
          updatedAt: now,
          syncStatus: SyncStatus.pending,
        ),
      );
    }

    await putWo(
      id: woReleased,
      number: 'WO-TRIAL-001',
      product: 'Aluminum Housing',
      barcode: '8901234567890',
      target: 48,
      status: WorkOrderStatus.released,
    );
    await putWo(
      id: woRunning,
      number: 'WO-TRIAL-002',
      product: 'Control Board',
      barcode: '8901234567891',
      target: 24,
      status: WorkOrderStatus.inProgress,
    );
    await putWo(
      id: woPending,
      number: 'WO-TRIAL-003',
      product: 'Aluminum Housing',
      barcode: '8901234567890',
      target: 100,
      status: WorkOrderStatus.pendingPlanning,
    );
    await putWo(
      id: woClosed,
      number: 'WO-TRIAL-004',
      product: 'Spare Gasket',
      barcode: '8901234567892',
      target: 12,
      status: WorkOrderStatus.closed,
    );

    await _boxes.put(
      ProductionBoxModel(
        id: 'box-trial-open',
        boxNumber: 'B-1',
        uniqueCode: 'TRIAL-OPEN-001',
        qrData: 'TRIAL-OPEN-001',
        workOrderId: woRunning,
        packagingTypeId: pkgId,
        maxCapacity: 12,
        contentCounter: 5,
        currentStatus: ProductionBoxStatus.inProduction,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await _boxes.put(
      ProductionBoxModel(
        id: 'box-trial-transit',
        boxNumber: 'B-2',
        uniqueCode: 'TRIAL-QC-001',
        qrData: 'TRIAL-QC-001',
        workOrderId: woRunning,
        packagingTypeId: pkgId,
        maxCapacity: 12,
        contentCounter: 12,
        currentStatus: ProductionBoxStatus.inTransit,
        createdAt: now.subtract(const Duration(hours: 3)),
        updatedAt: now.subtract(const Duration(hours: 1)),
        inTransitAt: now.subtract(const Duration(hours: 1)),
      ),
    );
    await _boxes.put(
      ProductionBoxModel(
        id: 'box-trial-passed',
        boxNumber: 'B-3',
        uniqueCode: 'TRIAL-FG-001',
        qrData: 'TRIAL-FG-001',
        workOrderId: woClosed,
        packagingTypeId: pkgId,
        maxCapacity: 12,
        contentCounter: 12,
        currentStatus: ProductionBoxStatus.qcPassed,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        inTransitAt: now.subtract(const Duration(hours: 5)),
      ),
    );
    await _boxes.put(
      ProductionBoxModel(
        id: 'box-trial-locked',
        boxNumber: 'B-4',
        uniqueCode: 'TRIAL-LOCK-001',
        qrData: 'TRIAL-LOCK-001',
        workOrderId: woRunning,
        packagingTypeId: pkgId,
        maxCapacity: 12,
        contentCounter: 12,
        currentStatus: ProductionBoxStatus.locked,
        createdAt: now.subtract(const Duration(hours: 6)),
        updatedAt: now.subtract(const Duration(hours: 4)),
        inTransitAt: now.subtract(const Duration(hours: 5)),
      ),
    );

    await _store.upsert(
      SopStoreKeys.workOrderPlans,
      {
        'work_order_id': woReleased,
        'line_name': 'Line-A',
        'target_start': now.toIso8601String(),
        'target_end': now.add(const Duration(days: 2)).toIso8601String(),
        'sales_order_id': 'so-trial-confirmed',
      },
      idField: 'work_order_id',
    );
    await _store.upsert(
      SopStoreKeys.workOrderPlans,
      {
        'work_order_id': woPending,
        'line_name': 'Line-B',
        'target_start': now.add(const Duration(days: 1)).toIso8601String(),
        'target_end': now.add(const Duration(days: 4)).toIso8601String(),
        'sales_order_id': 'so-trial-pending',
      },
      idField: 'work_order_id',
    );
  }

  Future<void> _seedCatalog() async {
    if (_products.getAll().isNotEmpty) return;
    final now = _clock().toUtc();
    await _products.putAll([
      CatalogProductModel(
        id: 'prd-housing',
        name: 'Aluminum Housing',
        barcode: '8901234567890',
        isRegistered: true,
        createdAt: now,
        updatedAt: now,
      ),
      CatalogProductModel(
        id: 'prd-board',
        name: 'Control Board',
        barcode: '8901234567891',
        isRegistered: true,
        createdAt: now,
        updatedAt: now,
      ),
      CatalogProductModel(
        id: 'prd-gasket',
        name: 'Spare Gasket',
        barcode: '8901234567892',
        isRegistered: false,
        createdAt: now,
        updatedAt: now,
      ),
    ]);
  }

  Future<void> _seedInventoryAndBom() async {
    await _bom.ensureStandardUnits();
    if (_bom.items().isNotEmpty) return;
    const pcs = 'pcs';
    final housing = await _bom.saveItem(
      ItemInput(
        code: 'FG-HOUSING',
        name: 'Aluminum Housing',
        kind: ItemKind.finished,
        sector: ManufacturingSector.electronics,
        baseUomId: pcs,
        description: 'Trial finished good',
        active: true,
        stock: ScaledQuantity.tryParse('20') ?? ScaledQuantity.zero,
      ),
    );
    final aluminum = await _bom.saveItem(
      ItemInput(
        code: 'RAW-ALU',
        name: 'Aluminum Blank',
        kind: ItemKind.raw,
        sector: ManufacturingSector.electronics,
        baseUomId: pcs,
        description: 'Trial raw material (intentionally short for MRP)',
        active: true,
        stock: ScaledQuantity.tryParse('10') ?? ScaledQuantity.zero,
      ),
    );
    final screw = await _bom.saveItem(
      ItemInput(
        code: 'RAW-SCREW',
        name: 'M3 Screw',
        kind: ItemKind.raw,
        sector: ManufacturingSector.electronics,
        baseUomId: pcs,
        description: 'Fastener',
        active: true,
        stock: ScaledQuantity.tryParse('500') ?? ScaledQuantity.zero,
      ),
    );
    await _bom.saveBom(
      BomInput(
        id: 'bom-housing-v1',
        code: 'BOM-HOUSING-1',
        parentItemId: housing.id,
        version: '1',
        baseQuantity: ScaledQuantity.one,
        baseUomId: pcs,
        orderQuantity: ScaledQuantity.tryParse('100'),
        orderUomId: pcs,
        status: BomStatus.active,
        notes: 'Trial BOM for MRP / material issue',
        lines: [
          BomLine(
            id: 'bomline-alu',
            itemId: aluminum.id,
            quantity: ScaledQuantity.one,
            uomId: pcs,
            level: 1,
            scrapPercent: ScaledQuantity.tryParse('5') ?? ScaledQuantity.zero,
            phase: 'form',
            position: 0,
          ),
          BomLine(
            id: 'bomline-screw',
            itemId: screw.id,
            quantity: ScaledQuantity.tryParse('4') ?? ScaledQuantity.one,
            uomId: pcs,
            level: 1,
            scrapPercent: ScaledQuantity.zero,
            phase: 'assemble',
            position: 1,
          ),
        ],
      ),
    );
  }

  Future<void> _seedSopDocuments() async {
    if (_store.readAll(SopStoreKeys.salesOrders).isNotEmpty) return;
    final now = _clock().toUtc();

    await _store.writeAll(SopStoreKeys.buyers, [
      {
        'id': 'buyer-acme',
        'name': 'Acme Industri',
        'credit_limit': 100000000,
        'min_price': 1000,
      },
      {
        'id': 'buyer-nusantara',
        'name': 'Nusantara Parts',
        'credit_limit': 25000000,
        'min_price': 1500,
      },
    ]);

    await _store.writeAll(SopStoreKeys.salesOrders, [
      SalesOrder(
        id: 'so-trial-pending',
        soNumber: 'SO-TRIAL-001',
        buyerName: 'Acme Industri',
        productName: 'Aluminum Housing',
        quantity: 100,
        unitPrice: 2500,
        targetDate: now.add(const Duration(days: 10)),
        shipTo: 'Jl. Produksi 1, Bekasi',
        specialSpec: 'Anodize clear',
        status: SalesOrderStatus.pendingPlanning,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ).toJson(),
      SalesOrder(
        id: 'so-trial-confirmed',
        soNumber: 'SO-TRIAL-002',
        buyerName: 'Nusantara Parts',
        productName: 'Control Board',
        quantity: 24,
        unitPrice: 18000,
        targetDate: now.add(const Duration(days: 7)),
        shipTo: 'Gudang Cikarang B2',
        specialSpec: '',
        status: SalesOrderStatus.confirmed,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(hours: 12)),
        plannedDate: now.add(const Duration(days: 2)),
      ).toJson(),
      SalesOrder(
        id: 'so-trial-delayed',
        soNumber: 'SO-TRIAL-003',
        buyerName: 'Acme Industri',
        productName: 'Spare Gasket',
        quantity: 60,
        unitPrice: 1200,
        targetDate: now.subtract(const Duration(days: 1)),
        shipTo: 'Jl. Produksi 1, Bekasi',
        specialSpec: 'Food grade',
        status: SalesOrderStatus.delayed,
        createdAt: now.subtract(const Duration(days: 8)),
        updatedAt: now.subtract(const Duration(hours: 6)),
        plannedDate: now.subtract(const Duration(days: 2)),
      ).toJson(),
    ]);

    await _store.writeAll(SopStoreKeys.purchaseRequisitions, [
      {
        'id': 'pr-trial-1',
        'pr_number': 'PR-TRIAL-001',
        'item_name': 'Aluminum Blank',
        'quantity': 90,
        'unit': 'pcs',
        'source_so_id': 'so-trial-pending',
        'status': 'open',
        'created_at': now.toIso8601String(),
      },
    ]);

    await _store.writeAll(SopStoreKeys.warehouseLocations, [
      {'id': 'loc-a01', 'code': 'A-01', 'name': 'Rak A-01 FG'},
      {'id': 'loc-a02', 'code': 'A-02', 'name': 'Rak A-02 FG'},
      {'id': 'loc-qc', 'code': 'QC-HOLD', 'name': 'Quarantine hold'},
    ]);

    await _store.writeAll(SopStoreKeys.pickLists, [
      {
        'id': 'pl-trial-1',
        'number': 'PL-TRIAL-001',
        'buyer_name': 'Nusantara Parts',
        'sales_order_id': 'so-trial-confirmed',
        'lines': [
          {
            'product_name': 'Control Board',
            'quantity': 24,
            'scanned': 0,
          },
        ],
        'status': 'open',
        'created_at': now.toIso8601String(),
      },
    ]);

    await _store.writeAll(SopStoreKeys.materialIssues, [
      {
        'id': 'mi-trial-1',
        'work_order_id': 'wo-trial-running',
        'item_name': 'M3 Screw',
        'quantity': 20,
        'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
      },
    ]);

    await _store.writeAll(SopStoreKeys.downtimeEvents, [
      {
        'id': 'dt-trial-1',
        'work_order_id': 'wo-trial-running',
        'reason': 'Setup',
        'minutes': 25,
        'created_at': now.subtract(const Duration(hours: 4)).toIso8601String(),
      },
    ]);

    await _store.writeAll(SopStoreKeys.scrapEvents, [
      {
        'id': 'sc-trial-1',
        'work_order_id': 'wo-trial-running',
        'quantity': 2,
        'reason': 'Scratch',
        'created_at': now.subtract(const Duration(hours: 3)).toIso8601String(),
      },
    ]);

    await _store.writeAll(SopStoreKeys.qcInspections, [
      {
        'id': 'qc-trial-1',
        'box_id': 'box-trial-passed',
        'kind': 'finalInspection',
        'sample_size': 5,
        'passed_qty': 5,
        'rework_qty': 0,
        'rejected_qty': 0,
        'disposition': 'passed',
        'coa_text': 'CoA TRIAL-FG-001 · passed 5 / sample 5',
        'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
      },
      {
        'id': 'qc-trial-2',
        'box_id': 'box-trial-locked',
        'kind': 'inLine',
        'sample_size': 5,
        'passed_qty': 0,
        'rework_qty': 1,
        'rejected_qty': 4,
        'disposition': 'locked',
        'coa_text': '',
        'created_at': now.subtract(const Duration(hours: 4)).toIso8601String(),
      },
    ]);

    await _store.writeAll(SopStoreKeys.auditLogs, [
      {
        'id': 'audit-trial-1',
        'action': 'seed.trial',
        'entity_type': 'system',
        'entity_id': 'sop_trial_seed_v1',
        'actor_role': 'admin',
        'summary': 'Loaded SOP trial dummy data',
        'created_at': now.toIso8601String(),
      },
    ]);
  }
}
