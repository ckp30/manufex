import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/sales/data/sales_order_service.dart';
import 'package:manufex/features/sales/domain/sales_order.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_invoice_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_invoice_model.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_stock_service.dart';
import 'package:uuid/uuid.dart';

class WarehouseLocation {
  const WarehouseLocation({
    required this.id,
    required this.code,
    required this.name,
  });

  final String id;
  final String code;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'code': code, 'name': name};

  factory WarehouseLocation.fromJson(Map<String, dynamic> json) {
    return WarehouseLocation(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }
}

class PutawayRecord {
  const PutawayRecord({
    required this.id,
    required this.boxId,
    required this.locationCode,
    required this.createdAt,
  });

  final String id;
  final String boxId;
  final String locationCode;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'box_id': boxId,
    'location_code': locationCode,
    'created_at': createdAt.toIso8601String(),
  };

  factory PutawayRecord.fromJson(Map<String, dynamic> json) {
    return PutawayRecord(
      id: json['id'] as String,
      boxId: json['box_id'] as String? ?? '',
      locationCode: json['location_code'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

enum PickListStatus { open, picking, packed, closed }

class PickListLine {
  const PickListLine({
    required this.productName,
    required this.quantity,
    required this.scanned,
  });

  final String productName;
  final int quantity;
  final int scanned;

  bool get matched => scanned == quantity;

  Map<String, dynamic> toJson() => {
    'product_name': productName,
    'quantity': quantity,
    'scanned': scanned,
  };

  factory PickListLine.fromJson(Map<String, dynamic> json) {
    return PickListLine(
      productName: json['product_name'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 0,
      scanned: json['scanned'] as int? ?? 0,
    );
  }

  PickListLine copyWith({int? scanned}) {
    return PickListLine(
      productName: productName,
      quantity: quantity,
      scanned: scanned ?? this.scanned,
    );
  }
}

class PickList {
  const PickList({
    required this.id,
    required this.number,
    required this.buyerName,
    required this.salesOrderId,
    required this.lines,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String number;
  final String buyerName;
  final String? salesOrderId;
  final List<PickListLine> lines;
  final PickListStatus status;
  final DateTime createdAt;

  bool get allMatched => lines.every((line) => line.matched);

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'buyer_name': buyerName,
    'sales_order_id': salesOrderId,
    'lines': [for (final line in lines) line.toJson()],
    'status': status.name,
    'created_at': createdAt.toIso8601String(),
  };

  factory PickList.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'];
    return PickList(
      id: json['id'] as String,
      number: json['number'] as String? ?? '',
      buyerName: json['buyer_name'] as String? ?? '',
      salesOrderId: json['sales_order_id'] as String?,
      lines: [
        for (final row in (rawLines is List ? rawLines : const []))
          if (row is Map) PickListLine.fromJson(Map<String, dynamic>.from(row)),
      ],
      status: switch (json['status'] as String?) {
        'picking' => PickListStatus.picking,
        'packed' => PickListStatus.packed,
        'closed' => PickListStatus.closed,
        _ => PickListStatus.open,
      },
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  PickList copyWith({
    List<PickListLine>? lines,
    PickListStatus? status,
  }) {
    return PickList(
      id: id,
      number: number,
      buyerName: buyerName,
      salesOrderId: salesOrderId,
      lines: lines ?? this.lines,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}

enum DeliveryOrderStatus { draft, dispatched }

class DeliveryOrderDoc {
  const DeliveryOrderDoc({
    required this.id,
    required this.number,
    required this.buyerName,
    required this.productName,
    required this.quantity,
    required this.boxIds,
    required this.status,
    required this.createdAt,
    this.pickListId,
  });

  final String id;
  final String number;
  final String buyerName;
  final String productName;
  final int quantity;
  final List<String> boxIds;
  final DeliveryOrderStatus status;
  final DateTime createdAt;
  final String? pickListId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'buyer_name': buyerName,
    'product_name': productName,
    'quantity': quantity,
    'box_ids': boxIds.join(','),
    'status': status.name,
    'created_at': createdAt.toIso8601String(),
    'pick_list_id': pickListId,
  };

  factory DeliveryOrderDoc.fromJson(Map<String, dynamic> json) {
    return DeliveryOrderDoc(
      id: json['id'] as String,
      number: json['number'] as String? ?? '',
      buyerName: json['buyer_name'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 0,
      boxIds: (json['box_ids'] as String? ?? '')
          .split(',')
          .where((id) => id.isNotEmpty)
          .toList(),
      status: (json['status'] as String?) == 'dispatched'
          ? DeliveryOrderStatus.dispatched
          : DeliveryOrderStatus.draft,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      pickListId: json['pick_list_id'] as String?,
    );
  }
}

class WarehouseLogisticsService {
  WarehouseLogisticsService({
    required SopJsonStore store,
    required ProductionBoxLocalService boxes,
    required WarehouseStockService stock,
    required WarehouseInvoiceLocalService invoices,
    required SalesOrderService salesOrders,
    required AuditLogService audit,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _store = store,
       _boxes = boxes,
       _stock = stock,
       _invoices = invoices,
       _salesOrders = salesOrders,
       _audit = audit,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final SopJsonStore _store;
  final ProductionBoxLocalService _boxes;
  final WarehouseStockService _stock;
  final WarehouseInvoiceLocalService _invoices;
  final SalesOrderService _salesOrders;
  final AuditLogService _audit;
  final Uuid _uuid;
  final DateTime Function() _clock;

  List<WarehouseLocation> locations() {
    final rows = _store
        .readAll(SopStoreKeys.warehouseLocations)
        .map(WarehouseLocation.fromJson)
        .toList();
    if (rows.isNotEmpty) return rows;
    return const [
      WarehouseLocation(id: 'loc_a1', code: 'A-01', name: 'Rack A-01'),
      WarehouseLocation(id: 'loc_b1', code: 'B-01', name: 'Rack B-01'),
    ];
  }

  Future<WarehouseLocation> upsertLocation(WarehouseLocation location) async {
    await _store.upsert(
      SopStoreKeys.warehouseLocations,
      location.toJson(),
      idField: 'id',
    );
    return location;
  }

  Future<PutawayRecord> putaway({
    required String boxId,
    required String locationCode,
  }) async {
    final box = _boxes.getById(boxId);
    if (box == null) {
      throw const NotFoundException('Box not found.');
    }
    if (box.currentStatus == ProductionBoxStatus.locked) {
      throw const CacheException('Locked QC boxes cannot be put away.');
    }
    if (!box.currentStatus.isReceivableByWarehouse &&
        box.currentStatus != ProductionBoxStatus.completed) {
      throw const CacheException('Box is not ready for putaway.');
    }
    final record = PutawayRecord(
      id: _uuid.v4(),
      boxId: boxId,
      locationCode: locationCode.trim(),
      createdAt: _clock(),
    );
    await _store.upsert(SopStoreKeys.putaways, record.toJson(), idField: 'id');
    return record;
  }

  List<PutawayRecord> putaways() {
    return _store
        .readAll(SopStoreKeys.putaways)
        .map(PutawayRecord.fromJson)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<PickList> generatePickList({
    String? salesOrderId,
    String? buyerName,
    String? productName,
    int? quantity,
  }) async {
    final now = _clock();
    SalesOrder? so;
    if (salesOrderId != null) {
      so = _salesOrders.list().cast<SalesOrder?>().firstWhere(
        (row) => row?.id == salesOrderId,
        orElse: () => null,
      );
    }
    final buyer = (so?.buyerName ?? buyerName ?? '').trim();
    final product = (so?.productName ?? productName ?? '').trim();
    final qty = so?.quantity ?? quantity ?? 0;
    if (buyer.isEmpty || product.isEmpty || qty <= 0) {
      throw const CacheException('Pick list needs buyer, product, and quantity.');
    }
    final pick = PickList(
      id: _uuid.v4(),
      number: 'PL-${now.millisecondsSinceEpoch % 1000000}',
      buyerName: buyer,
      salesOrderId: so?.id,
      lines: [PickListLine(productName: product, quantity: qty, scanned: 0)],
      status: PickListStatus.open,
      createdAt: now,
    );
    await _store.upsert(SopStoreKeys.pickLists, pick.toJson(), idField: 'id');
    return pick;
  }

  List<PickList> pickLists() {
    return _store.readAll(SopStoreKeys.pickLists).map(PickList.fromJson).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<PickList> scanPick({
    required String pickListId,
    required String productName,
    int quantity = 1,
  }) async {
    final current = pickLists().cast<PickList?>().firstWhere(
      (row) => row?.id == pickListId,
      orElse: () => null,
    );
    if (current == null) {
      throw const NotFoundException('Pick list not found.');
    }
    final key = productName.trim().toLowerCase();
    final index = current.lines.indexWhere(
      (line) => line.productName.toLowerCase() == key,
    );
    if (index < 0) {
      throw const CacheException('Wrong item for this pick list.');
    }
    final line = current.lines[index];
    final nextScanned = line.scanned + quantity;
    if (nextScanned > line.quantity) {
      throw const CacheException('Scanned quantity exceeds pick list demand.');
    }
    final lines = [...current.lines];
    lines[index] = line.copyWith(scanned: nextScanned);
    final updated = current.copyWith(
      lines: lines,
      status: lines.every((row) => row.matched)
          ? PickListStatus.packed
          : PickListStatus.picking,
    );
    await _store.upsert(
      SopStoreKeys.pickLists,
      updated.toJson(),
      idField: 'id',
    );
    return updated;
  }

  Future<DeliveryOrderDoc> dispatchFromPickList(String pickListId) async {
    final pick = pickLists().cast<PickList?>().firstWhere(
      (row) => row?.id == pickListId,
      orElse: () => null,
    );
    if (pick == null) {
      throw const NotFoundException('Pick list not found.');
    }
    if (!pick.allMatched) {
      throw const CacheException('Pick list is not fully verified.');
    }
    final line = pick.lines.first;
    final available = _stock.availableQuantity(line.productName);
    if (line.quantity > available) {
      throw CacheException(
        'Not enough finished goods on hand for ${line.productName} ($available).',
      );
    }
    final holdings = _stock.explain(line.productName);
    final selected = <String>[];
    var remaining = line.quantity;
    for (final item in holdings) {
      for (final box in item.boxes) {
        if (remaining <= 0) break;
        selected.add(box.boxId);
        remaining -= box.quantity;
      }
    }
    if (remaining > 0 || selected.isEmpty) {
      throw CacheException(
        'Unable to allocate boxes for ${line.productName}.',
      );
    }
    final now = _clock();
    final invoice = WarehouseInvoiceModel(
      id: _uuid.v4(),
      number: 'DO-${now.millisecondsSinceEpoch % 1000000}',
      buyerName: pick.buyerName,
      productName: line.productName,
      quantity: line.quantity,
      boxIds: selected.join(','),
      createdAt: now,
    );
    await _invoices.put(invoice);
    final doc = DeliveryOrderDoc(
      id: invoice.id,
      number: invoice.number,
      buyerName: invoice.buyerName,
      productName: invoice.productName,
      quantity: invoice.quantity,
      boxIds: selected,
      status: DeliveryOrderStatus.dispatched,
      createdAt: now,
      pickListId: pickListId,
    );
    await _store.upsert(
      SopStoreKeys.deliveryOrders,
      doc.toJson(),
      idField: 'id',
    );
    final closed = pick.copyWith(status: PickListStatus.closed);
    await _store.upsert(SopStoreKeys.pickLists, closed.toJson(), idField: 'id');
    await _audit.record(
      action: 'do.dispatch',
      entityType: 'delivery_order',
      entityId: doc.id,
      actorRole: 'warehouse_staff',
      summary: 'Dispatched ${doc.number}',
    );
    return doc;
  }

  List<DeliveryOrderDoc> deliveryOrders() {
    return _store
        .readAll(SopStoreKeys.deliveryOrders)
        .map(DeliveryOrderDoc.fromJson)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}
