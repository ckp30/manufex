import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_stock_service.dart';

class WarehouseOutboundPage extends StatefulWidget {
  const WarehouseOutboundPage({super.key});

  @override
  State<WarehouseOutboundPage> createState() => _WarehouseOutboundPageState();
}

class _WarehouseOutboundPageState extends State<WarehouseOutboundPage> {
  final _stock = sl<WarehouseStockService>();
  final _buyer = TextEditingController();
  final _demand = TextEditingController();
  String? _product;
  String? _invoiceNumber;

  @override
  void dispose() {
    _buyer.dispose();
    _demand.dispose();
    _stock.session = null;
    super.dispose();
  }

  List<String> get _products => _stock.productsOnHand();

  Future<void> _start() async {
    final demand = int.tryParse(_demand.text.trim());
    final product = _product;
    if (product == null) {
      _show(AppStrings.of(context).chooseProduct);
      return;
    }
    try {
      _stock.beginOutbound(
        buyerName: _buyer.text,
        productName: product,
        demand: demand ?? 0,
      );
      setState(() => _invoiceNumber = null);
    } on CacheException catch (error) {
      _show(AppStrings.of(context).phrase(error.message));
    }
  }

  Future<void> _scan() async {
    if (_stock.session == null) {
      await _start();
      if (_stock.session == null || !mounted) return;
    }
    final code = await context.push<String>(AppRoutes.warehouseOutboundScan);
    if (code == null || !mounted) return;
    try {
      _stock.addScannedBox(code);
      setState(() {});
    } on CacheException catch (error) {
      _show(AppStrings.of(context).phrase(error.message));
    } on NotFoundException catch (_) {
      _show(AppStrings.of(context).boxNotFound);
    }
  }

  Future<void> _invoice() async {
    try {
      final invoice = await _stock.createInvoice();
      if (!mounted) return;
      setState(() => _invoiceNumber = invoice.number);
      _show(AppStrings.of(context).invoiceCreated(invoice.number));
    } on CacheException catch (error) {
      _show(AppStrings.of(context).phrase(error.message));
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).phrase(message))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final session = _stock.session;
    final products = _products;
    return Scaffold(
      appBar: AppBar(title: Text(text.outbound)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            text.outboundHint,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _buyer,
            decoration: InputDecoration(labelText: text.buyerName),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: products.contains(_product) ? _product : null,
            decoration: InputDecoration(labelText: text.productFallback),
            items: [
              for (final name in products)
                DropdownMenuItem(value: name, child: Text(name)),
            ],
            onChanged: (value) => setState(() => _product = value),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _demand,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: text.demandPcs),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _scan,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: Text(text.scanBox),
          ),
          if (session != null) ...[
            const SizedBox(height: 20),
            Text(
              '${session.buyerName} · ${session.productName}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              text.scannedDemand(session.scanned, session.demand),
              style: TextStyle(
                color: session.matches ? AppColors.mint : AppColors.rose,
                fontWeight: FontWeight.w700,
              ),
            ),
            for (final box in session.boxes)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${box.boxNumber} · ${box.woNumber}'),
                trailing: Text(
                  '${box.receivedQuantity ?? box.expectedQuantity} pcs',
                ),
              ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: session.matches ? _invoice : null,
              child: Text(text.createInvoice),
            ),
          ],
          if (_invoiceNumber != null) ...[
            const SizedBox(height: 16),
            Text(
              text.invoiceNumber(_invoiceNumber!),
              style: const TextStyle(
                color: AppColors.mint,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
