import 'dart:async';

import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/presentation/bom_copy.dart';
import 'package:manufex/features/bom/presentation/bom_master_dialogs.dart';
import 'package:manufex/features/bom/presentation/inventory_widgets.dart';
import 'package:qr_flutter/qr_flutter.dart';

class InventoryDetailPage extends StatefulWidget {
  const InventoryDetailPage({
    required this.directory,
    required this.itemId,
    super.key,
  });

  final BomDirectory directory;
  final String itemId;

  @override
  State<InventoryDetailPage> createState() => _InventoryDetailPageState();
}

class _InventoryDetailPageState extends State<InventoryDetailPage> {
  StreamSubscription<void>? _changes;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _changes = widget.directory.changes.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  InventoryItem? get _item {
    for (final item in widget.directory.items()) {
      if (item.id == widget.itemId) return item;
    }
    return null;
  }

  UnitOfMeasure? _unit(String id) {
    for (final unit in widget.directory.units()) {
      if (unit.id == id) return unit;
    }
    return null;
  }

  Future<void> _adjust(InventoryItem item, int delta) async {
    final next = delta > 0
        ? item.stock + ScaledQuantity.one
        : item.stock - ScaledQuantity.one;
    if (next.isNegative || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.directory.saveItem(
        ItemInput(
          id: item.id,
          code: item.code,
          name: item.name,
          kind: item.kind,
          category: item.category,
          sector: item.sector,
          baseUomId: item.baseUomId,
          description: item.description,
          active: item.active,
          stock: next,
        ),
      );
    } on CacheException catch (error) {
      if (!mounted) return;
      final copy = BomCopy.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(copy.issue(BomIssue(error.message)))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(InventoryItem item) async {
    final copy = BomCopy.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.deleteMaterial),
        content: Text(item.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(copy.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(copy.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.directory.deleteItem(item.id);
      if (mounted) Navigator.of(context).pop();
    } on CacheException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(copy.issue(BomIssue(error.message)))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final item = _item;
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(copy.stockDetail),
          actions: [
            if (item != null) ...[
              IconButton(
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => showInventoryItemDialog(
                  context: context,
                  directory: widget.directory,
                  item: item,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.rose),
                onPressed: () => _delete(item),
              ),
            ],
          ],
        ),
        body: item == null
            ? Center(
                child: Text(
                  copy.missingStock,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              )
            : _body(copy, item),
      ),
    );
  }

  Widget _body(BomCopy copy, InventoryItem item) {
    final unit = _unit(item.baseUomId);
    final unitCode = unit?.code ?? '';
    final quantity = item.stock.format(decimalComma: copy.indonesian);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        InventoryGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                copy.categoryLabel(item.category).toUpperCase(),
                style: const TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.name,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.code,
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              Text(
                copy.stockLine(quantity, unitCode),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              InventoryStockBadge(item: item, unitCode: unitCode),
            ],
          ),
        ),
        const SizedBox(height: 16),
        InventoryGlassCard(
          child: Row(
            children: [
              _CircleAction(
                icon: Icons.remove_rounded,
                onPressed: item.stock.isZero || _busy
                    ? null
                    : () => _adjust(item, -1),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      copy.onHand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        unitCode.isEmpty ? quantity : '$quantity $unitCode',
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _CircleAction(
                icon: Icons.add_rounded,
                onPressed: _busy ? null : () => _adjust(item, 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        InventoryGlassCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.code,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.code,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      copy.lastChanged,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatChangedAt(item.updatedAt, copy.indonesian),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: QrImageView(data: item.code, size: 92),
              ),
            ],
          ),
        ),
        if (item.description.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          InventoryGlassCard(
            child: Text(
              item.description,
              style: const TextStyle(height: 1.5, color: AppColors.textMuted),
            ),
          ),
        ],
      ],
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceHigh,
        foregroundColor: AppColors.text,
        minimumSize: const Size(52, 52),
      ),
      icon: Icon(icon),
    );
  }
}
