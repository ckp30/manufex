import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/app/widgets/role_page_guide.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_invoice_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_return_local_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_logistics_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_stock_service.dart';
import 'package:manufex/features/warehouse/domain/entities/warehouse_manifest.dart';
import 'package:manufex/features/warehouse/genui/warehouse_search_panel.dart';
import 'package:manufex/features/warehouse/presentation/widgets/warehouse_logistics_panel.dart';

class WarehousePage extends StatefulWidget {
  const WarehousePage({super.key});

  @override
  State<WarehousePage> createState() => _WarehousePageState();
}

class _WarehousePageState extends State<WarehousePage> {
  final _receipts = sl<WarehouseReceiptService>();
  final _stock = sl<WarehouseStockService>();
  final _guideStockKey = GlobalKey();
  final _guideActionKey = GlobalKey();
  final _guideLogisticsKey = GlobalKey();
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
    final checks = _receipts.orderChecks();
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(text.warehouse),
          actions: const [ProfileAppBarAction()],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            RolePageGuide(
              role: UserRole.warehouseStaff,
              route: AppRoutes.warehouse,
              steps: [
                CoachmarkStep(
                  title: text.indonesian ? 'Stok gudang' : 'Warehouse stock',
                  body: text.indonesian
                      ? 'Pantau ringkasan stok inbound/tersedia di sini.'
                      : 'Monitor inbound/available stock summary here.',
                  key: _guideStockKey,
                ),
                CoachmarkStep(
                  title: text.indonesian ? 'Scan & aksi' : 'Scan & actions',
                  body: text.indonesian
                      ? 'Scan inbound, buat outbound, atau catat retur buyer.'
                      : 'Scan inbound, create outbound, or record buyer return.',
                  key: _guideActionKey,
                ),
                CoachmarkStep(
                  title: text.indonesian ? 'Logistik' : 'Logistics',
                  body: text.indonesian
                      ? 'Gunakan panel logistik untuk proses pengiriman/aksi lanjutan.'
                      : 'Use logistics panel for shipping/follow-up actions.',
                  key: _guideLogisticsKey,
                ),
              ],
            ),
            Container(
              key: _guideStockKey,
              child: _StockCard(snapshot: _snapshot, text: text),
            ),
            const SizedBox(height: 16),
            Container(
              key: _guideActionKey,
              child: _ActionCard(
                text: text,
                onScan: () => context.push(AppRoutes.warehouseScan),
                onOutbound: () => context.push(AppRoutes.warehouseOutbound),
                onReturn: _recordReturn,
              ),
            ),
            const SizedBox(height: 16),
            WarehouseSearchPanel(stock: _stock),
            if (sl.isRegistered<WarehouseLogisticsService>()) ...[
              const SizedBox(height: 22),
              Container(
                key: _guideLogisticsKey,
                child: const WarehouseLogisticsPanel(),
              ),
            ],
            const SizedBox(height: 22),
            _SectionTitle(title: text.inbound, count: checks.length),
            const SizedBox(height: 10),
            if (checks.isEmpty)
              _EmptyNote(text.noReceivedOrders)
            else
              for (final check in checks) ...[
                _InfoCard(
                  icon: Icons.assignment_outlined,
                  title: '${check.woNumber} · ${check.productName}',
                  subtitle: text.boxFill(
                    check.receivedQuantity,
                    check.targetQuantity,
                  ),
                  badge: check.matches ? text.matches : text.notYetMatching,
                  badgeColor: check.matches ? AppColors.mint : AppColors.rose,
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 14),
            _SectionTitle(title: text.receipts, count: _rows.length),
            const SizedBox(height: 10),
            if (_rows.isEmpty)
              _EmptyNote(text.noBoxesReceived)
            else
              for (final row in _rows) ...[
                _InfoCard(
                  icon: Icons.inventory_2_outlined,
                  title: '${row.boxNumber} · ${row.woNumber}',
                  subtitle: text.receivedLine(
                    row.receivedQuantity ?? 0,
                    row.expectedQuantity,
                  ),
                  badge: text.syncState(row.syncStatus.name),
                  badgeColor: AppColors.textMuted,
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }
}

class _StockCard extends StatelessWidget {
  const _StockCard({required this.snapshot, required this.text});

  final StockSnapshot snapshot;
  final AppStrings text;

  @override
  Widget build(BuildContext context) {
    return _Surface(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text.productionStock,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${snapshot.onHand} pcs',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 32,
                    letterSpacing: -0.8,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  text.stockMovement(
                    snapshot.received,
                    snapshot.shipped,
                    snapshot.returned,
                  ),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.mint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.warehouse_outlined, color: AppColors.mint),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.text,
    required this.onScan,
    required this.onOutbound,
    required this.onReturn,
  });

  final AppStrings text;
  final VoidCallback onScan;
  final VoidCallback onOutbound;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return _Surface(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _ActionRow(
            icon: Icons.qr_code_scanner_rounded,
            label: text.scanInboundBox,
            accent: AppColors.mint,
            onTap: onScan,
          ),
          const Divider(height: 1, color: AppColors.border),
          _ActionRow(
            icon: Icons.local_shipping_outlined,
            label: text.outbound,
            accent: AppColors.indigo,
            onTap: onOutbound,
          ),
          const Divider(height: 1, color: AppColors.border),
          _ActionRow(
            icon: Icons.assignment_return_outlined,
            label: text.buyerReturn,
            accent: AppColors.amber,
            onTap: onReturn,
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textFaint),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const Spacer(),
        Text(
          '$count',
          style: const TextStyle(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.badgeColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    return _Surface(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.textMuted, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  badge,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return _Surface(
      child: Text(
        message,
        style: const TextStyle(color: AppColors.textMuted, height: 1.4),
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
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
