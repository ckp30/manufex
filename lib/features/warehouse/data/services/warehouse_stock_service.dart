import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_invoice_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_return_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_invoice_model.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_return_model.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_service.dart';
import 'package:manufex/features/warehouse/domain/entities/warehouse_manifest.dart';
import 'package:uuid/uuid.dart';

class StockSnapshot {
  const StockSnapshot({
    required this.received,
    required this.shipped,
    required this.returned,
  });

  final int received;
  final int shipped;
  final int returned;

  int get onHand => received - shipped + returned;
}

class OutboundSession {
  OutboundSession({
    required this.buyerName,
    required this.productName,
    required this.demand,
  });

  final String buyerName;
  final String productName;
  final int demand;
  final List<WarehouseManifest> boxes = [];

  int get scanned => boxes.fold<int>(
    0,
    (sum, box) => sum + (box.receivedQuantity ?? box.expectedQuantity),
  );

  bool get matches => scanned == demand;
}

/// Outbound invoices, buyer returns, and production stock on hand.
class WarehouseStockService {
  WarehouseStockService({
    required WarehouseReceiptService receipts,
    required WarehouseInvoiceLocalService invoices,
    required WarehouseReturnLocalService returns,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _receipts = receipts,
       _invoices = invoices,
       _returns = returns,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final WarehouseReceiptService _receipts;
  final WarehouseInvoiceLocalService _invoices;
  final WarehouseReturnLocalService _returns;
  final Uuid _uuid;
  final DateTime Function() _clock;

  OutboundSession? session;

  StockSnapshot snapshot() {
    final received = _receipts.stockOnHand();
    final shipped = _invoices.getAll().fold<int>(
      0,
      (sum, invoice) => sum + invoice.quantity,
    );
    final returned = _returns.getAll().fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );
    return StockSnapshot(
      received: received,
      shipped: shipped,
      returned: returned,
    );
  }

  List<String> productsOnHand() {
    final names = <String>{};
    for (final row in _receipts.receipts()) {
      if (_shippedBoxIds().contains(row.boxId)) continue;
      names.add(row.productName);
    }
    final list = names.toList()..sort();
    return list;
  }

  int availableQuantity(String productName) {
    var total = 0;
    final shipped = _shippedBoxIds();
    for (final row in _receipts.receipts()) {
      if (row.productName != productName || shipped.contains(row.boxId)) {
        continue;
      }
      total += row.receivedQuantity ?? row.expectedQuantity;
    }
    return total;
  }

  void beginOutbound({
    required String buyerName,
    required String productName,
    required int demand,
  }) {
    final buyer = buyerName.trim();
    if (buyer.isEmpty) {
      throw const CacheException('Nama buyer wajib diisi.');
    }
    if (demand < 1) {
      throw const CacheException('Demand harus lebih dari 0.');
    }
    final available = availableQuantity(productName);
    if (demand > available) {
      throw CacheException('Demand melebihi stok $productName ($available).');
    }
    session = OutboundSession(
      buyerName: buyer,
      productName: productName,
      demand: demand,
    );
  }

  WarehouseManifest addScannedBox(String code) {
    final current = session;
    if (current == null) {
      throw const CacheException('Isi demand buyer terlebih dahulu.');
    }
    final manifest = _receipts.lookup(code);
    if (!manifest.alreadyReceived) {
      throw const CacheException('Box belum diterima.');
    }
    if (manifest.productName != current.productName) {
      throw const CacheException('Isi box tidak sesuai demand.');
    }
    if (_shippedBoxIds().contains(manifest.boxId) ||
        current.boxes.any((box) => box.boxId == manifest.boxId)) {
      throw const CacheException('Box ini sudah discan.');
    }
    final qty = manifest.receivedQuantity ?? manifest.expectedQuantity;
    if (current.scanned + qty > current.demand) {
      throw const CacheException('Isi box melebihi sisa demand.');
    }
    current.boxes.add(manifest);
    return manifest;
  }

  Future<WarehouseInvoiceModel> createInvoice() async {
    final current = session;
    if (current == null || !current.matches) {
      throw const CacheException('Isi box belum sesuai demand.');
    }
    final now = _clock();
    final sequence = _invoices.getAll().length + 1;
    final invoice = WarehouseInvoiceModel(
      id: _uuid.v4(),
      number: 'INV-${sequence.toString().padLeft(4, '0')}',
      buyerName: current.buyerName,
      productName: current.productName,
      quantity: current.scanned,
      boxIds: current.boxes.map((box) => box.boxId).join(','),
      createdAt: now,
    );
    await _invoices.put(invoice);
    session = null;
    return invoice;
  }

  Future<WarehouseReturnModel> recordReturn({
    required String buyerName,
    required String productName,
    required int quantity,
  }) async {
    final buyer = buyerName.trim();
    final product = productName.trim();
    if (buyer.isEmpty || product.isEmpty) {
      throw const CacheException('Buyer dan produk wajib diisi.');
    }
    if (quantity < 1) {
      throw const CacheException('Jumlah pengembalian harus lebih dari 0.');
    }
    final item = WarehouseReturnModel(
      id: _uuid.v4(),
      buyerName: buyer,
      productName: product,
      quantity: quantity,
      createdAt: _clock(),
    );
    await _returns.put(item);
    return item;
  }

  List<WarehouseInvoiceModel> invoices() => _invoices.newestFirst();

  List<WarehouseReturnModel> returns() => _returns.newestFirst();

  Set<String> _shippedBoxIds() {
    final ids = <String>{};
    for (final invoice in _invoices.getAll()) {
      ids.addAll(invoice.boxes);
    }
    return ids;
  }
}
