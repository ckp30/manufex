import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/ppic/data/ppic_service.dart';
import 'package:manufex/features/ppic/domain/ppic_models.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/sales/domain/sales_order.dart';
import 'package:manufex/features/sop/sop_checklist.dart';

class PpicPage extends StatefulWidget {
  const PpicPage({super.key});

  @override
  State<PpicPage> createState() => _PpicPageState();
}

class _PpicPageState extends State<PpicPage> {
  final _ppic = sl<PpicService>();
  final _woNumber = TextEditingController();
  final _product = TextEditingController();
  final _qty = TextEditingController(text: '100');
  final _barcode = TextEditingController();
  final _line = TextEditingController(text: 'Line-1');
  late List<SalesOrder> _demand = _ppic.pendingDemand();
  late List<WorkOrderModel> _queue = _ppic.planningQueue();
  late List<PurchaseRequisition> _prs = _ppic.purchaseRequisitions();
  MrpRunResult? _mrp;
  String? _error;
  String? _linkedSoId;

  @override
  void dispose() {
    _woNumber.dispose();
    _product.dispose();
    _qty.dispose();
    _barcode.dispose();
    _line.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _demand = _ppic.pendingDemand();
      _queue = _ppic.planningQueue();
      _prs = _ppic.purchaseRequisitions();
    });
  }

  void _runMrp() {
    setState(() => _error = null);
    try {
      final result = _ppic.runMrp(
        productName: _product.text,
        orderQty: int.tryParse(_qty.text.trim()) ?? 0,
      );
      setState(() => _mrp = result);
    } on CacheException catch (error) {
      setState(() => _error = error.message);
    }
  }

  Future<void> _createPrs() async {
    final mrp = _mrp;
    if (mrp == null) return;
    try {
      await _ppic.createPrsFromMrp(mrp: mrp, sourceSoId: _linkedSoId);
      _reload();
    } on CacheException catch (error) {
      setState(() => _error = error.message);
    }
  }

  Future<void> _createWo() async {
    setState(() => _error = null);
    try {
      await _ppic.createWorkOrder(
        woNumber: _woNumber.text,
        productName: _product.text,
        targetQuantity: int.tryParse(_qty.text.trim()) ?? 0,
        barcode: _barcode.text,
        lineName: _line.text,
        targetStart: DateTime.now(),
        targetEnd: DateTime.now().add(const Duration(days: 3)),
        salesOrderId: _linkedSoId,
      );
      _reload();
    } on CacheException catch (error) {
      setState(() => _error = error.message);
    }
  }

  Future<void> _release(WorkOrderModel order) async {
    try {
      await _ppic.releaseWorkOrder(order.id);
      _reload();
    } on CacheException catch (error) {
      setState(() => _error = error.message);
    } on NotFoundException catch (error) {
      setState(() => _error = error.message);
    }
  }

  void _useDemand(SalesOrder order) {
    setState(() {
      _linkedSoId = order.id;
      _product.text = order.productName;
      _qty.text = '${order.quantity}';
      _barcode.text = order.productName;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('PPIC / Planning'),
          actions: const [ProfileAppBarAction()],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SopChecklistCard(role: UserRole.ppic),
            const SizedBox(height: 16),
            Text(
              'Demand pending planning',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final so in _demand)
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
                              '${so.soNumber} · ${so.productName}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${so.buyerName} · ${so.quantity}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _useDemand(so),
                        child: const Text('Pilih'),
                      ),
                    ],
                  ),
                ),
              ),
            if (_demand.isEmpty)
              const Text('Belum ada SO pending. Buat demand manual di bawah.'),
            const SizedBox(height: 16),
            TextField(
              controller: _woNumber,
              decoration: const InputDecoration(
                labelText: 'Nomor WO (opsional)',
                hintText: 'Kosongkan untuk nomor otomatis',
              ),
            ),
            TextField(
              controller: _product,
              decoration: const InputDecoration(labelText: 'Produk'),
            ),
            TextField(
              controller: _qty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Qty'),
            ),
            TextField(
              controller: _barcode,
              decoration: const InputDecoration(labelText: 'Barcode produk'),
            ),
            TextField(
              controller: _line,
              decoration: const InputDecoration(labelText: 'Lini / mesin'),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.rose)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _runMrp,
                  child: const Text('MRP Run'),
                ),
                OutlinedButton(
                  onPressed: _mrp == null ? null : _createPrs,
                  child: const Text('Buat PR'),
                ),
                FilledButton(
                  onPressed: _createWo,
                  child: const Text('Buat WO'),
                ),
              ],
            ),
            if (_mrp != null) ...[
              const SizedBox(height: 12),
              Text(
                'MRP ${_mrp!.productName}: ${_mrp!.shortages.length} shortage(s)',
              ),
              for (final line in _mrp!.lines)
                Text(
                  '${line.itemName}: need ${line.requiredQty} '
                  '(on-hand ${line.onHand}, on-order ${line.onOrder})'
                  '${line.isShort ? ' · SHORT ${line.shortfall}' : ''}',
                  style: TextStyle(
                    color: line.isShort ? AppColors.rose : AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
            ],
            const SizedBox(height: 24),
            Text(
              'Purchase requisitions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final pr in _prs)
              ListTile(
                dense: true,
                title: Text('${pr.prNumber} · ${pr.itemName}'),
                subtitle: Text('${pr.quantity} ${pr.unit} · ${pr.status.name}'),
              ),
            const SizedBox(height: 16),
            Text(
              'WO planning queue',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final order in _queue)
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
                              '${order.woNumber} · ${order.productName}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${order.targetQuantity} pcs · ${order.status.storageValue}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          // Theme uses Size.fromHeight → infinite width; Row forbids that.
                          minimumSize: const Size(0, 36),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _release(order),
                        child: const Text('Release'),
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
