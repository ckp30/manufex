import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';

/// Admin product catalog grid and product create/edit dialog.
class AdminCatalogPanel extends StatelessWidget {
  const AdminCatalogPanel({
    required this.registered,
    required this.unregistered,
    required this.products,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final int registered;
  final int unregistered;
  final List<CatalogProduct> products;
  final ValueChanged<CatalogProduct> onEdit;
  final ValueChanged<CatalogProduct> onDelete;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _CountCard(
                label: text.registered,
                count: registered,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CountCard(
                label: text.notRegistered,
                count: unregistered,
                color: AppColors.rose,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          text.products,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        if (products.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              text.noProductsYet,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.72,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return _ProductTile(
                product: product,
                onTap: () => onEdit(product),
                onLongPress: () => onDelete(product),
              );
            },
          ),
      ],
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.onTap,
    required this.onLongPress,
  });

  final CatalogProduct product;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final registered = product.isRegistered;
    final tone = registered ? AppColors.mint : AppColors.rose;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tone.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                product.barcode,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                registered ? text.registered : text.notRegistered,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tone,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminProductDialog extends StatefulWidget {
  const AdminProductDialog({required this.catalog, this.product, super.key});

  final CatalogService catalog;
  final CatalogProduct? product;

  @override
  State<AdminProductDialog> createState() => _AdminProductDialogState();
}

class _AdminProductDialogState extends State<AdminProductDialog> {
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _barcode = TextEditingController(
    text: widget.product?.barcode ?? '',
  );
  late var _registered = widget.product?.isRegistered ?? true;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _barcode.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.catalog.save(
        id: widget.product?.id,
        name: _name.text,
        barcode: _barcode.text,
        isRegistered: _registered,
      );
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
    final editing = widget.product != null;
    return AlertDialog(
      title: Text(editing ? text.updateProduct : text.createProduct),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: text.name),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _barcode,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(labelText: text.barcode),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(text.registered),
            subtitle: Text(text.registeredScanHint(_registered)),
            value: _registered,
            onChanged: _saving
                ? null
                : (value) => setState(() => _registered = value),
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
