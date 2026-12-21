import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/sales/data/sales_order_service.dart';
import 'package:manufex/features/sales/domain/sales_order.dart';
import 'package:manufex/features/sop/sop_checklist.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_logistics_service.dart';

class WarehouseLogisticsPanel extends StatefulWidget {
  const WarehouseLogisticsPanel({super.key});

  @override
  State<WarehouseLogisticsPanel> createState() =>
      _WarehouseLogisticsPanelState();
}

class _WarehouseLogisticsPanelState extends State<WarehouseLogisticsPanel> {
  final _logistics = sl<WarehouseLogisticsService>();
  final _sales = sl<SalesOrderService>();
  final _boxId = TextEditingController();
  final _location = TextEditingController(text: 'A-01');
  final _buyer = TextEditingController();
  final _product = TextEditingController();
  final _qty = TextEditingController(text: '10');
  final _scanProduct = TextEditingController();
  String? _activePickId;
  String? _message;

  @override
  void dispose() {
    _boxId.dispose();
    _location.dispose();
    _buyer.dispose();
    _product.dispose();
    _qty.dispose();
    _scanProduct.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _message = null);
    try {
      await action();
      setState(() => _message = 'OK');
    } on CacheException catch (error) {
      setState(() => _message = error.message);
    } on NotFoundException catch (error) {
      setState(() => _message = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final picks = _logistics.pickLists();
    final dos = _logistics.deliveryOrders();
    final readySos = _sales
        .list()
        .where(
          (so) =>
              so.status == SalesOrderStatus.confirmed ||
              so.status == SalesOrderStatus.delayed,
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SopChecklistCard(role: UserRole.warehouseStaff),
        const SizedBox(height: 12),
        Text('Putaway', style: Theme.of(context).textTheme.titleMedium),
        TextField(
          controller: _boxId,
          decoration: const InputDecoration(
            labelText: 'Box id / unique code id',
          ),
        ),
        TextField(
          controller: _location,
          decoration: const InputDecoration(labelText: 'Lokasi rak/bin'),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => _run(() async {
              await _logistics.putaway(
                boxId: _boxId.text.trim(),
                locationCode: _location.text,
              );
            }),
            child: const Text('Confirm putaway'),
          ),
        ),
        const SizedBox(height: 12),
        Text('Pick list', style: Theme.of(context).textTheme.titleMedium),
        for (final so in readySos.take(5))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${so.soNumber} · ${so.productName}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => _run(() async {
                    final pick = await _logistics.generatePickList(
                      salesOrderId: so.id,
                    );
                    _activePickId = pick.id;
                  }),
                  child: const Text('Generate'),
                ),
              ],
            ),
          ),
        TextField(
          controller: _buyer,
          decoration: const InputDecoration(labelText: 'Buyer (manual)'),
        ),
        TextField(
          controller: _product,
          decoration: const InputDecoration(labelText: 'Produk (manual)'),
        ),
        TextField(
          controller: _qty,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Qty'),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => _run(() async {
              final pick = await _logistics.generatePickList(
                buyerName: _buyer.text,
                productName: _product.text,
                quantity: int.tryParse(_qty.text.trim()) ?? 0,
              );
              _activePickId = pick.id;
            }),
            child: const Text('Generate manual pick list'),
          ),
        ),
        if (_activePickId != null) ...[
          Text('Active pick: $_activePickId'),
          TextField(
            controller: _scanProduct,
            decoration: const InputDecoration(labelText: 'Scan product name'),
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => _run(() async {
                  await _logistics.scanPick(
                    pickListId: _activePickId!,
                    productName: _scanProduct.text,
                  );
                }),
                child: const Text('Verify pick scan'),
              ),
              FilledButton(
                onPressed: () => _run(() async {
                  await _logistics.dispatchFromPickList(_activePickId!);
                }),
                child: const Text('Dispatch DO'),
              ),
            ],
          ),
        ],
        if (_message != null)
          Text(_message!, style: const TextStyle(color: AppColors.mint)),
        const SizedBox(height: 12),
        Text('Pick lists', style: Theme.of(context).textTheme.titleMedium),
        for (final pick in picks.take(8))
          ListTile(
            dense: true,
            title: Text('${pick.number} · ${pick.buyerName}'),
            subtitle: Text(pick.status.name),
            onTap: () => setState(() => _activePickId = pick.id),
          ),
        Text('Delivery orders', style: Theme.of(context).textTheme.titleMedium),
        for (final doc in dos.take(8))
          ListTile(
            dense: true,
            title: Text('${doc.number} · ${doc.productName}'),
            subtitle: Text(
              '${doc.quantity} · ${doc.status.name} · ${doc.buyerName}',
            ),
          ),
      ],
    );
  }
}
