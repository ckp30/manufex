import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_invoice_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_return_local_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_stock_service.dart';
import 'package:manufex/features/warehouse/domain/entities/warehouse_manifest.dart';

class WarehousePage extends StatefulWidget {
  const WarehousePage({super.key});

  @override
  State<WarehousePage> createState() => _WarehousePageState();
}

class _WarehousePageState extends State<WarehousePage> {
  final _receipts = sl<WarehouseReceiptService>();
  final _stock = sl<WarehouseStockService>();
  late final List<StreamSubscription<dynamic>> _changes;
  late StockSnapshot _snapshot = _stock.snapshot();
  late List<WarehouseManifest> _rows = _receipts.receipts();

  @override
  void initState() {
    super.initState();
    _changes = [
      sl<WarehouseInboundLocalService>().watch().listen(
        (_) => _scheduleReload(),
      ),
      sl<WarehouseInvoiceLocalService>().watch().listen(
        (_) => _scheduleReload(),
      ),
      sl<WarehouseReturnLocalService>().watch().listen(
        (_) => _scheduleReload(),
      ),
    ];
  }

  @override
  void dispose() {
    for (final subscription in _changes) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  void _scheduleReload() {
    scheduleMicrotask(_reload);
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _snapshot = _stock.snapshot();
      _rows = _receipts.receipts();
    });
  }

  Future<void> _recordReturn() async {
    final input = await showDialog<_ReturnInput>(
      context: context,
      builder: (context) => const _BuyerReturnDialog(),
    );
    if (input == null || !mounted) return;
    try {
      await _stock.recordReturn(
        buyerName: input.buyer,
        productName: input.product,
        quantity: input.quantity,
      );
      _reload();
    } on CacheException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).phrase(error.message))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(text.warehouse),
        actions: const [ProfileAppBarAction()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.mint.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text.productionStock,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_snapshot.onHand} pcs',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 28,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text.stockMovement(
                    _snapshot.received,
                    _snapshot.shipped,
                    _snapshot.returned,
                  ),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            text.inbound,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          if (_receipts.orderChecks().isEmpty)
            Text(
              text.noReceivedOrders,
              style: const TextStyle(color: AppColors.textMuted),
            )
          else
            for (final check in _receipts.orderChecks()) ...[
              const SizedBox(height: 8),
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  title: Text('${check.woNumber} · ${check.productName}'),
                  subtitle: Text(
                    text.boxFill(check.receivedQuantity, check.targetQuantity),
                  ),
                  trailing: Text(
                    check.matches ? text.matches : text.notYetMatching,
                    style: TextStyle(
                      color: check.matches ? AppColors.mint : AppColors.rose,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.push(AppRoutes.warehouseScan),
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: Text(text.scanInboundBox),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push(AppRoutes.warehouseOutbound),
            icon: const Icon(Icons.local_shipping_outlined),
            label: Text(text.outbound),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _recordReturn,
            icon: const Icon(Icons.assignment_return_outlined),
            label: Text(text.buyerReturn),
          ),
          const SizedBox(height: 20),
          Text(
            text.receipts,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          if (_rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                text.noBoxesReceived,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            for (final row in _rows) ...[
              const SizedBox(height: 8),
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  title: Text('${row.boxNumber} · ${row.woNumber}'),
                  subtitle: Text(
                    text.receivedLine(
                      row.receivedQuantity ?? 0,
                      row.expectedQuantity,
                    ),
                  ),
                  trailing: Text(
                    row.syncStatus.name,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _ReturnInput {
  const _ReturnInput({
    required this.buyer,
    required this.product,
    required this.quantity,
  });

  final String buyer;
  final String product;
  final int quantity;
}

class _BuyerReturnDialog extends StatefulWidget {
  const _BuyerReturnDialog();

  @override
  State<_BuyerReturnDialog> createState() => _BuyerReturnDialogState();
}

class _BuyerReturnDialogState extends State<_BuyerReturnDialog> {
  final _buyer = TextEditingController();
  final _product = TextEditingController();
  final _quantity = TextEditingController();

  @override
  void dispose() {
    _buyer.dispose();
    _product.dispose();
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(text.buyerReturn),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _buyer,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: text.buyerName),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _product,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: text.productFallback),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _quantity,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: text.quantity),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(text.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            _ReturnInput(
              buyer: _buyer.text,
              product: _product.text,
              quantity: int.tryParse(_quantity.text.trim()) ?? 0,
            ),
          ),
          child: Text(text.save),
        ),
      ],
    );
  }
}
