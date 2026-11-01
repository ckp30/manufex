import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/sales/data/sales_order_service.dart';
import 'package:manufex/features/sales/domain/sales_order.dart';
import 'package:manufex/features/sop/sop_checklist.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final _sales = sl<SalesOrderService>();
  final _buyer = TextEditingController(text: 'Default Buyer');
  final _product = TextEditingController();
  final _qty = TextEditingController(text: '100');
  final _price = TextEditingController(text: '1500');
  final _shipTo = TextEditingController();
  final _spec = TextEditingController();
  late List<SalesOrder> _orders = _sales.list();
  String? _error;

  @override
  void dispose() {
    _buyer.dispose();
    _product.dispose();
    _qty.dispose();
    _price.dispose();
    _shipTo.dispose();
    _spec.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() => _error = null);
    try {
      await _sales.create(
        buyerName: _buyer.text,
        productName: _product.text,
        quantity: int.tryParse(_qty.text.trim()) ?? 0,
        unitPrice: double.tryParse(_price.text.trim()) ?? 0,
        targetDate: DateTime.now().add(const Duration(days: 14)),
        shipTo: _shipTo.text,
        specialSpec: _spec.text,
      );
      setState(() => _orders = _sales.list());
      _product.clear();
      _spec.clear();
    } on CacheException catch (error) {
      setState(() => _error = error.message);
    } on NotFoundException catch (error) {
      setState(() => _error = error.message);
    }
  }

  Future<void> _flagDelay(SalesOrder order) async {
    await _sales.flagDelayed(order.id);
    setState(() => _orders = _sales.list());
  }

  @override
  Widget build(BuildContext context) {
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Sales / Commercial'),
          actions: const [ProfileAppBarAction()],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SopChecklistCard(role: UserRole.sales),
            const SizedBox(height: 16),
            Text('Entry Sales Order', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _buyer,
              decoration: const InputDecoration(labelText: 'Buyer'),
            ),
            TextField(
              controller: _product,
              decoration: const InputDecoration(labelText: 'Item / produk'),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Qty'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Harga'),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _shipTo,
              decoration: const InputDecoration(labelText: 'Alamat kirim'),
            ),
            TextField(
              controller: _spec,
              decoration: const InputDecoration(labelText: 'Spesifikasi khusus'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.rose)),
            ],
            const SizedBox(height: 12),
            FilledButton(onPressed: _create, child: const Text('Simpan SO')),
            const SizedBox(height: 24),
            Text('Order tracking', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final order in _orders)
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${order.soNumber} · ${order.productName}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '${order.buyerName} · ${order.quantity} pcs · '
                              '${order.status.storageValue}'
                              '${order.plannedDate == null ? '' : ' · plan ${order.plannedDate!.toIso8601String().substring(0, 10)}'}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (order.status == SalesOrderStatus.confirmed)
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => _flagDelay(order),
                          child: const Text('Delay'),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
