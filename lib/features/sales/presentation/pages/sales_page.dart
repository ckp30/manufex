import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/app/widgets/role_page_guide.dart';
import 'package:manufex/app/router/routes.dart';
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
  final _price = TextEditingController(text: '1.500');
  final _shipTo = TextEditingController();
  final _spec = TextEditingController();
  late List<SalesOrder> _orders = _sales.list();

  final _formKey = GlobalKey();
  final _createKey = GlobalKey();
  final _listKey = GlobalKey();
  SalesOrder? _editingOrder;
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

  bool _canModify(SalesOrder order) =>
      order.status == SalesOrderStatus.draft ||
      order.status == SalesOrderStatus.pendingPlanning ||
      order.status == SalesOrderStatus.delayed;

  String? _validateInputs() {
    if (_buyer.text.trim().isEmpty) return 'Buyer wajib diisi.';
    if (_product.text.trim().isEmpty) return 'Item / produk wajib diisi.';
    final qty = _parseIntId(_qty.text);
    if (qty <= 0) return 'Qty harus lebih dari 0.';
    final price = _parseAmountId(_price.text);
    if (price <= 0) return 'Harga harus lebih dari 0.';
    if (_shipTo.text.trim().isEmpty) return 'Alamat kirim wajib diisi.';
    return null;
  }

  void _startEdit(SalesOrder order) {
    setState(() {
      _editingOrder = order;
      _error = null;
      _buyer.text = order.buyerName;
      _product.text = order.productName;
      _qty.text = '${order.quantity}';
      _price.text = _formatIdrNumber(order.unitPrice);
      _shipTo.text = order.shipTo;
      _spec.text = order.specialSpec;
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingOrder = null;
      _error = null;
      _product.clear();
      _spec.clear();
      _qty.text = '100';
      _price.text = '1.500';
      _shipTo.clear();
    });
  }

  Future<void> _save() async {
    final validationError = _validateInputs();
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }
    setState(() => _error = null);
    try {
      if (_editingOrder != null) {
        await _sales.update(
          id: _editingOrder!.id,
          buyerName: _buyer.text,
          productName: _product.text,
          quantity: _parseIntId(_qty.text),
          unitPrice: _parseAmountId(_price.text),
          targetDate: _editingOrder!.targetDate,
          shipTo: _shipTo.text,
          specialSpec: _spec.text,
        );
        setState(() {
          _editingOrder = null;
          _orders = _sales.list();
        });
      } else {
        await _sales.create(
          buyerName: _buyer.text,
          productName: _product.text,
          quantity: _parseIntId(_qty.text),
          unitPrice: _parseAmountId(_price.text),
          targetDate: DateTime.now().add(const Duration(days: 14)),
          shipTo: _shipTo.text,
          specialSpec: _spec.text,
        );
        setState(() => _orders = _sales.list());
      }
      _product.clear();
      _spec.clear();
      _shipTo.clear();
      _qty.text = '100';
      _price.text = '1.500';
    } on CacheException catch (error) {
      setState(() => _error = error.message);
    } on NotFoundException catch (error) {
      setState(() => _error = error.message);
    }
  }

  Future<void> _delete(SalesOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Sales Order'),
        content: Text('Hapus ${order.soNumber} (${order.productName})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _sales.delete(order.id);
      setState(() {
        if (_editingOrder?.id == order.id) _editingOrder = null;
        _orders = _sales.list();
        _error = null;
      });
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

  Future<void> _showDetail(SalesOrder order) async {
    String fmtDate(DateTime? value) {
      if (value == null) return '-';
      final local = value.toLocal();
      final y = local.year.toString().padLeft(4, '0');
      final m = local.month.toString().padLeft(2, '0');
      final d = local.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }

    Widget row(String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value.isEmpty ? '-' : value,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      );
    }

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Detail ${order.soNumber}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              row('Status', order.status.storageValue),
              row('Buyer', order.buyerName),
              row('Produk', order.productName),
              row('Qty', '${order.quantity} pcs'),
              row('Harga', 'Rp ${_formatIdrNumber(order.unitPrice)}'),
              row('Total', 'Rp ${_formatIdrNumber(order.lineTotal)}'),
              row('Target kirim', fmtDate(order.targetDate)),
              row('Planned date', fmtDate(order.plannedDate)),
              row('Alamat kirim', order.shipTo),
              row('Spesifikasi', order.specialSpec),
              row('Dibuat', fmtDate(order.createdAt)),
              row('Diupdate', fmtDate(order.updatedAt)),
            ],
          ),
        ),
        actions: [
          if (_canModify(order))
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _startEdit(order);
              },
              child: const Text('Ubah'),
            ),
          if (_canModify(order))
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _delete(order);
              },
              child: const Text(
                'Hapus',
                style: TextStyle(color: AppColors.rose),
              ),
            ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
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
            RolePageGuide(
              role: UserRole.sales,
              route: AppRoutes.sales,
              steps: [
                CoachmarkStep(
                  title: 'Isi Sales Order',
                  body: 'Isi buyer, produk, qty, dan harga pesanan.',
                  key: _formKey,
                ),
                CoachmarkStep(
                  title: 'Simpan order',
                  body: 'Tekan tombol buat/simpan untuk menambahkan SO.',
                  key: _createKey,
                ),
                CoachmarkStep(
                  title: 'Pantau daftar SO',
                  body: 'Pantau status SO sampai diproses PPIC.',
                  key: _listKey,
                ),
              ],
            ),
            const SopChecklistCard(role: UserRole.sales),
            const SizedBox(height: 16),
            Text(
              _editingOrder == null
                  ? 'Entry Sales Order'
                  : 'Ubah ${_editingOrder!.soNumber}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              key: _formKey,
              controller: _buyer,
              decoration: const InputDecoration(labelText: 'Buyer *'),
            ),
            TextField(
              controller: _product,
              decoration: const InputDecoration(labelText: 'Item / produk *'),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Qty *'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_IdrThousandsFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Harga *',
                      hintText: 'contoh: 100.000',
                    ),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _shipTo,
              decoration: const InputDecoration(labelText: 'Alamat kirim *'),
            ),
            TextField(
              controller: _spec,
              decoration: const InputDecoration(
                labelText: 'Spesifikasi khusus',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.rose)),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    key: _createKey,
                    onPressed: _save,
                    child: Text(
                      _editingOrder == null ? 'Simpan SO' : 'Update SO',
                    ),
                  ),
                ),
                if (_editingOrder != null) ...[
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: _cancelEdit,
                    child: const Text('Batal'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Order tracking',
              key: _listKey,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final order in _orders)
              Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _showDetail(order),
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${order.buyerName} · ${order.quantity} pcs · Rp ${_formatIdrNumber(order.unitPrice)} · '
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
                        if (_canModify(order))
                          IconButton(
                            tooltip: 'Ubah',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _startEdit(order),
                            icon: const Icon(Icons.edit_outlined, size: 20),
                          ),
                        if (_canModify(order))
                          IconButton(
                            tooltip: 'Hapus',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _delete(order),
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: AppColors.rose,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Parses a numeric amount entered in Indonesian format.
/// Accepts "100000", "100.000", "1.000.000", "100,5", "1.000.000,50".
double _parseAmountId(String raw) {
  var s = raw.trim().replaceAll(' ', '').replaceAll('\u00A0', '');
  if (s.isEmpty) return 0;

  final hasDot = s.contains('.');
  final hasComma = s.contains(',');
  if (hasDot && hasComma) {
    // Indonesian: dot = thousands, comma = decimal.
    s = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (hasComma) {
    // Comma as decimal when it looks like a decimal separator.
    final parts = s.split(',');
    if (parts.length == 2 && parts[1].length <= 2) {
      s = s.replaceAll(',', '.');
    } else {
      s = s.replaceAll(',', '');
    }
  } else if (hasDot) {
    // Dot as thousands when groups are 3 digits (e.g. 100.000 / 1.000.000).
    final parts = s.split('.');
    final looksLikeThousands =
        parts.length > 1 &&
        parts.skip(1).every((p) => p.length == 3) &&
        parts.first.isNotEmpty &&
        parts.first != '0';
    final looksLikeLeadingZeroDecimal = parts.length == 2 && parts.first == '0';
    if (looksLikeThousands && !looksLikeLeadingZeroDecimal) {
      s = s.replaceAll('.', '');
    }
    // Otherwise keep dot as decimal separator for double.tryParse.
  }

  return double.tryParse(s) ?? 0;
}

int _parseIntId(String raw) {
  final value = _parseAmountId(raw);
  return value.round();
}

String _formatIdrNumber(num value) {
  final digits = value.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final left = digits.length - i;
    buf.write(digits[i]);
    if (left > 1 && left % 3 == 1) buf.write('.');
  }
  return buf.toString();
}

class _IdrThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue();
    }
    final normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final formatted = _formatIdrNumber(int.parse(normalized));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
