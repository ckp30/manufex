import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';
import 'package:manufex/features/production/data/services/work_order_admin_service.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';

/// Admin creates work orders. The production floor reads the same local box.
class AdminWorkOrderPanel extends StatefulWidget {
  const AdminWorkOrderPanel({this.reloadTick = 0, super.key});

  /// Bumped after a pull-to-refresh so this panel rereads local work orders.
  final int reloadTick;

  @override
  State<AdminWorkOrderPanel> createState() => _AdminWorkOrderPanelState();
}

class _AdminWorkOrderPanelState extends State<AdminWorkOrderPanel> {
  final _orders = sl<WorkOrderAdminService>();
  late List<WorkOrder> _items = _orders.list();

  @override
  void didUpdateWidget(AdminWorkOrderPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadTick != widget.reloadTick) {
      setState(() => _items = _orders.list());
    }
  }

  Future<void> _edit({WorkOrder? order}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _WorkOrderDialog(orders: _orders, order: order),
    );
    if (saved ?? false) setState(() => _items = _orders.list());
  }

  Future<void> _confirmDelete(WorkOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final text = AppStrings.of(context);
        return AlertDialog(
          title: Text(text.deleteWorkOrder),
          content: Text(
            text.deleteWorkOrderBody(order.woNumber, order.productName),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(text.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 48),
                backgroundColor: AppColors.rose,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(text.delete),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    try {
      await _orders.delete(order.id);
      if (!mounted) return;
      setState(() => _items = _orders.list());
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                text.workOrders,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 48),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              label: Text(text.add),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          text.workOrderHint,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text(text.noWorkOrdersYet)),
          )
        else
          for (var index = 0; index < _items.length; index++) ...[
            if (index > 0) const SizedBox(height: 8),
            _WorkOrderTile(
              order: _items[index],
              onEdit: () => _edit(order: _items[index]),
              onDelete: () => _confirmDelete(_items[index]),
            ),
          ],
      ],
    );
  }
}

class _WorkOrderTile extends StatelessWidget {
  const _WorkOrderTile({
    required this.order,
    required this.onEdit,
    required this.onDelete,
  });

  final WorkOrder order;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.mint.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order.woNumber} · ${order.productName}',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.of(
                        context,
                      ).barcodeTarget(order.barcode, order.targetQuantity),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: AppStrings.of(context).updateWorkOrder,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: AppStrings.of(context).deleteWorkOrder,
                onPressed: onDelete,
                color: AppColors.rose,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkOrderDialog extends StatefulWidget {
  const _WorkOrderDialog({required this.orders, this.order});

  final WorkOrderAdminService orders;
  final WorkOrder? order;

  @override
  State<_WorkOrderDialog> createState() => _WorkOrderDialogState();
}

class _WorkOrderDialogState extends State<_WorkOrderDialog> {
  late final _catalog = sl<CatalogService>();
  late final _number = TextEditingController(
    text: widget.order?.woNumber ?? '',
  );
  late final _product = TextEditingController(
    text: widget.order?.productName ?? '',
  );
  late final _target = TextEditingController(
    text: widget.order == null ? '' : '${widget.order!.targetQuantity}',
  );
  late String? _barcode = _lookupBarcode();
  var _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _product.addListener(_onProductChanged);
  }

  @override
  void dispose() {
    _product.removeListener(_onProductChanged);
    _number.dispose();
    _product.dispose();
    _target.dispose();
    super.dispose();
  }

  void _onProductChanged() {
    setState(() => _barcode = _lookupBarcode());
  }

  /// Catalog wins. An existing order keeps its barcode while the name is unchanged,
  /// so older work orders can still be edited before the catalog has that name.
  String? _lookupBarcode() {
    final fromCatalog = _catalog.barcodeForName(_product.text);
    if (fromCatalog != null) return fromCatalog;
    final order = widget.order;
    if (order == null) return null;
    final sameName =
        _product.text.trim().toLowerCase() ==
        order.productName.trim().toLowerCase();
    if (!sameName || order.barcode.trim().isEmpty) return null;
    return order.barcode;
  }

  List<CatalogProduct> get _suggestions {
    final query = _product.text.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final matches = [
      for (final product in _catalog.list())
        if (product.barcode.trim().isNotEmpty &&
            product.name.toLowerCase().contains(query) &&
            product.name.toLowerCase() != query)
          product,
    ];
    if (matches.length <= 5) return matches;
    return matches.sublist(0, 5);
  }

  Future<void> _save() async {
    final barcode = _barcode;
    if (barcode == null) {
      setState(() {
        _error = AppStrings.of(context).noCatalogBarcode;
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final order = widget.order;
      final target = int.tryParse(_target.text.trim()) ?? 0;
      if (order == null) {
        await widget.orders.create(
          woNumber: _number.text,
          productName: _product.text,
          barcode: barcode,
          targetQuantity: target,
        );
      } else {
        await widget.orders.update(
          id: order.id,
          woNumber: _number.text,
          productName: _product.text,
          barcode: barcode,
          targetQuantity: target,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CacheException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final editing = widget.order != null;
    return AlertDialog(
      scrollable: true,
      title: Text(editing ? text.updateWorkOrder : text.createWorkOrder),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _number,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: text.workOrderNumber),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _product,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: text.productName),
          ),
          if (_suggestions.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final product in _suggestions)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(product.name),
                subtitle: Text(product.barcode),
                onTap: _saving
                    ? null
                    : () {
                        _product.value = TextEditingValue(
                          text: product.name,
                          selection: TextSelection.collapsed(
                            offset: product.name.length,
                          ),
                        );
                      },
              ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _barcode == null
                  ? text.barcodeFromCatalog
                  : text.barcodeValue(_barcode!),
              style: TextStyle(
                color: _barcode == null ? AppColors.textMuted : AppColors.mint,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _target,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: text.targetQuantity),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              text.phrase(_error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(text.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(editing ? text.update : text.create),
        ),
      ],
    );
  }
}
