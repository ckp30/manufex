import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/features/sales/domain/sales_order.dart';
import 'package:uuid/uuid.dart';

class SalesOrderService {
  SalesOrderService(
    this._store,
    this._audit, {
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final SopJsonStore _store;
  final AuditLogService _audit;
  final Uuid _uuid;
  final DateTime Function() _clock;

  List<SalesOrder> list({SalesOrderStatus? status}) {
    final rows = _store
        .readAll(SopStoreKeys.salesOrders)
        .map(SalesOrder.fromJson)
        .toList();
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (status == null) return rows;
    return rows.where((order) => order.status == status).toList();
  }

  List<BuyerProfile> buyers() {
    final rows = _store
        .readAll(SopStoreKeys.buyers)
        .map(BuyerProfile.fromJson)
        .toList();
    if (rows.isNotEmpty) return rows;
    return const [
      BuyerProfile(
        id: 'buyer_default',
        name: 'Default Buyer',
        creditLimit: 50000000,
        minPrice: 1000,
      ),
    ];
  }

  Future<BuyerProfile> upsertBuyer(BuyerProfile buyer) async {
    await _store.upsert(SopStoreKeys.buyers, buyer.toJson(), idField: 'id');
    return buyer;
  }

  Future<SalesOrder> create({
    required String buyerName,
    required String productName,
    required int quantity,
    required double unitPrice,
    required DateTime targetDate,
    required String shipTo,
    String specialSpec = '',
  }) async {
    if (buyerName.trim().isEmpty) {
      throw const CacheException('Buyer wajib diisi.');
    }
    if (productName.trim().isEmpty) {
      throw const CacheException('Item / produk wajib diisi.');
    }
    if (quantity <= 0) {
      throw const CacheException('Quantity harus minimal 1.');
    }
    if (unitPrice <= 0) {
      throw const CacheException('Harga harus lebih dari 0.');
    }
    if (shipTo.trim().isEmpty) {
      throw const CacheException('Alamat kirim wajib diisi.');
    }
    final buyer = _buyerByName(buyerName);
    if (unitPrice < buyer.minPrice) {
      throw CacheException(
        'Unit price is below minimum ${buyer.minPrice.toStringAsFixed(0)}.',
      );
    }
    final total = unitPrice * quantity;
    final openCredit = _openCredit(buyerName) + total;
    if (openCredit > buyer.creditLimit) {
      throw CacheException(
        'Credit limit exceeded for $buyerName '
        '(${openCredit.toStringAsFixed(0)} / ${buyer.creditLimit.toStringAsFixed(0)}).',
      );
    }

    final now = _clock();
    final order = SalesOrder(
      id: _uuid.v4(),
      soNumber: 'SO-${now.millisecondsSinceEpoch % 1000000}',
      buyerName: buyerName.trim(),
      productName: productName.trim(),
      quantity: quantity,
      unitPrice: unitPrice,
      targetDate: targetDate,
      shipTo: shipTo.trim(),
      specialSpec: specialSpec.trim(),
      status: SalesOrderStatus.pendingPlanning,
      createdAt: now,
      updatedAt: now,
    );
    await _store.upsert(
      SopStoreKeys.salesOrders,
      order.toJson(),
      idField: 'id',
    );
    await _audit.record(
      action: 'so.create',
      entityType: 'sales_order',
      entityId: order.id,
      actorRole: 'sales',
      summary: 'Created ${order.soNumber} for ${order.buyerName}',
    );
    return order;
  }

  Future<SalesOrder> markPlanned(String id, DateTime plannedDate) async {
    final current = _byId(id);
    final updated = current.copyWith(
      status: SalesOrderStatus.confirmed,
      plannedDate: plannedDate,
      updatedAt: _clock(),
    );
    await _store.upsert(
      SopStoreKeys.salesOrders,
      updated.toJson(),
      idField: 'id',
    );
    await _audit.record(
      action: 'so.confirm',
      entityType: 'sales_order',
      entityId: id,
      actorRole: 'ppic',
      summary: 'Confirmed ${updated.soNumber} with plan date',
    );
    return updated;
  }

  Future<SalesOrder> flagDelayed(String id) async {
    final current = _byId(id);
    final updated = current.copyWith(
      status: SalesOrderStatus.delayed,
      updatedAt: _clock(),
    );
    await _store.upsert(
      SopStoreKeys.salesOrders,
      updated.toJson(),
      idField: 'id',
    );
    return updated;
  }

  Future<SalesOrder> update({
    required String id,
    required String buyerName,
    required String productName,
    required int quantity,
    required double unitPrice,
    required DateTime targetDate,
    required String shipTo,
    String specialSpec = '',
  }) async {
    final current = _byId(id);
    if (current.status == SalesOrderStatus.confirmed ||
        current.status == SalesOrderStatus.closed) {
      throw const CacheException(
        'Sales order yang sudah dikonfirmasi/selesai tidak bisa diubah.',
      );
    }
    if (buyerName.trim().isEmpty) {
      throw const CacheException('Buyer wajib diisi.');
    }
    if (productName.trim().isEmpty) {
      throw const CacheException('Item / produk wajib diisi.');
    }
    if (quantity <= 0) {
      throw const CacheException('Quantity harus minimal 1.');
    }
    if (unitPrice <= 0) {
      throw const CacheException('Harga harus lebih dari 0.');
    }
    if (shipTo.trim().isEmpty) {
      throw const CacheException('Alamat kirim wajib diisi.');
    }

    final buyer = _buyerByName(buyerName);
    if (unitPrice < buyer.minPrice) {
      throw CacheException(
        'Unit price is below minimum ${buyer.minPrice.toStringAsFixed(0)}.',
      );
    }
    final total = unitPrice * quantity;
    final openCredit = _openCredit(buyerName, excludeOrderId: id) + total;
    if (openCredit > buyer.creditLimit) {
      throw CacheException(
        'Credit limit exceeded for $buyerName '
        '(${openCredit.toStringAsFixed(0)} / ${buyer.creditLimit.toStringAsFixed(0)}).',
      );
    }

    final updated = current.copyWith(
      buyerName: buyerName.trim(),
      productName: productName.trim(),
      quantity: quantity,
      unitPrice: unitPrice,
      targetDate: targetDate,
      shipTo: shipTo.trim(),
      specialSpec: specialSpec.trim(),
      updatedAt: _clock(),
    );
    await _store.upsert(
      SopStoreKeys.salesOrders,
      updated.toJson(),
      idField: 'id',
    );
    await _audit.record(
      action: 'so.update',
      entityType: 'sales_order',
      entityId: id,
      actorRole: 'sales',
      summary: 'Updated ${updated.soNumber} for ${updated.buyerName}',
    );
    return updated;
  }

  Future<void> delete(String id) async {
    final current = _byId(id);
    if (current.status == SalesOrderStatus.confirmed ||
        current.status == SalesOrderStatus.closed) {
      throw const CacheException(
        'Sales order yang sudah dikonfirmasi/selesai tidak bisa dihapus.',
      );
    }
    await _store.remove(SopStoreKeys.salesOrders, id, idField: 'id');
    await _audit.record(
      action: 'so.delete',
      entityType: 'sales_order',
      entityId: id,
      actorRole: 'sales',
      summary: 'Deleted ${current.soNumber} (${current.buyerName})',
    );
  }

  SalesOrder _byId(String id) {
    for (final order in list()) {
      if (order.id == id) return order;
    }
    throw const NotFoundException('Sales order not found.');
  }

  BuyerProfile _buyerByName(String name) {
    final key = name.trim().toLowerCase();
    for (final buyer in buyers()) {
      if (buyer.name.toLowerCase() == key) return buyer;
    }
    return BuyerProfile(
      id: 'buyer_adhoc',
      name: name.trim(),
      creditLimit: 25000000,
      minPrice: 500,
    );
  }

  double _openCredit(String buyerName, {String? excludeOrderId}) {
    final key = buyerName.trim().toLowerCase();
    var total = 0.0;
    for (final order in list()) {
      if (excludeOrderId != null && order.id == excludeOrderId) continue;
      if (order.buyerName.toLowerCase() != key) continue;
      if (order.status == SalesOrderStatus.closed) continue;
      total += order.lineTotal;
    }
    return total;
  }
}
