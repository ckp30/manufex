import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/app/widgets/role_page_guide.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/bom_snapshot.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';
import 'package:manufex/features/ppic/data/ppic_service.dart';
import 'package:manufex/features/ppic/domain/ppic_models.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/data/services/floor_events_service.dart';
import 'package:manufex/features/production/domain/work_order_material_need.dart';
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
  late List<CatalogProduct> _catalogProducts = _loadCatalog();
  MrpRunResult? _mrp;
  String? _error;
  String? _linkedSoId;
  final _demandKey = GlobalKey();
  final _formKey = GlobalKey();
  final _actionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _product.addListener(_onPlanningInputChanged);
    _qty.addListener(_onPlanningInputChanged);
  }

  void _onPlanningInputChanged() {
    // Rebuild so the "Buat WO" guard reflects current product/qty vs MRP result.
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _product.removeListener(_onPlanningInputChanged);
    _qty.removeListener(_onPlanningInputChanged);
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
      _catalogProducts = _loadCatalog();
      _syncBarcodeFromProduct();
    });
  }

  List<CatalogProduct> _loadCatalog() {
    if (!sl.isRegistered<CatalogService>()) return const [];
    final list = sl<CatalogService>().list()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  CatalogProduct? _catalogForName(String name) {
    final key = name.trim().toLowerCase();
    if (key.isEmpty) return null;
    for (final product in _catalogProducts) {
      if (product.name.trim().toLowerCase() == key) return product;
    }
    return null;
  }

  void _selectCatalogProduct(CatalogProduct? product) {
    setState(() {
      if (product == null) {
        _product.clear();
        _barcode.clear();
        return;
      }
      _product.text = product.name;
      _barcode.text = product.barcode;
    });
  }

  void _syncBarcodeFromProduct() {
    final match = _catalogForName(_product.text);
    if (match != null) {
      _barcode.text = match.barcode;
    }
  }

  bool _mrpMatchesCurrentInput() {
    final mrp = _mrp;
    if (mrp == null) return false;
    final qty = int.tryParse(_qty.text.trim()) ?? 0;
    return mrp.productName.trim().toLowerCase() ==
            _product.text.trim().toLowerCase() &&
        mrp.orderQty == qty;
  }

  bool get _canCreateWo {
    final mrp = _mrp;
    return _mrpMatchesCurrentInput() &&
        mrp != null &&
        mrp.onHandShortages.isEmpty;
  }

  void _runMrp() {
    setState(() {
      _error = null;
      _mrp = null;
    });
    try {
      final selected = _catalogForName(_product.text);
      final result = _ppic.runMrp(
        productName: _product.text,
        orderQty: int.tryParse(_qty.text.trim()) ?? 0,
        catalogProductId: selected?.id,
      );
      setState(() => _mrp = result);
    } on CacheException catch (error) {
      setState(() {
        _mrp = null;
        _error = error.message;
      });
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
    final selectedProduct = _catalogForName(_product.text);
    if (selectedProduct == null) {
      setState(() {
        _error = 'Pilih produk dari katalog admin dulu. Barcode produk hanya didaftarkan oleh admin.';
      });
      return;
    }
    if (_barcode.text.trim().isEmpty) {
      _barcode.text = selectedProduct.barcode;
    }
    final mrp = _mrp;
    if (mrp == null || !_mrpMatchesCurrentInput()) {
      setState(() {
        _error =
            'Jalankan MRP Run dulu untuk produk & qty ini sebelum membuat WO.';
      });
      return;
    }
    if (mrp.onHandShortages.isNotEmpty) {
      setState(() {
        _error =
            'Tidak bisa membuat WO: stok/bahan di tangan tidak memenuhi demand '
            '(${mrp.onHandShortages.length} item shortage). Penuhi stok terlebih dahulu.';
      });
      return;
    }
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
    final catalog = _catalogForName(order.productName);
    setState(() {
      _linkedSoId = order.id;
      _product.text = order.productName;
      _qty.text = '${order.quantity}';
      _barcode.text = catalog?.barcode ?? '';
      if (catalog == null) {
        _error =
            'Produk "${order.productName}" belum terdaftar di katalog admin. '
            'Minta admin mendaftarkan barcode produk dulu.';
      } else {
        _error = null;
      }
    });
  }

  List<WorkOrderModel> get _activeWorkOrders {
    if (!sl.isRegistered<WorkOrderLocalService>()) return const [];
    final all = sl<WorkOrderLocalService>().getAll();
    final active = all.where((wo) => wo.status.isFloorReady).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return active;
  }

  _ActiveRecipe? _activeRecipeForProduct(String productName) {
    if (!sl.isRegistered<BomDirectory>()) return null;
    final snapshot = sl<BomDirectory>().snapshot();
    final key = productName.trim().toLowerCase();
    if (key.isEmpty) return null;

    final parentItems = snapshot.items.values
        .where((item) => item.name.trim().toLowerCase() == key)
        .toList();
    var recipe = parentItems.isEmpty
        ? null
        : snapshot.activeFor(parentItems.first.id);

    if (recipe == null) {
      String? catalogId;
      try {
        if (sl.isRegistered<CatalogService>()) {
          for (final product in sl<CatalogService>().list()) {
            if (product.name.trim().toLowerCase() == key) {
              catalogId = product.id;
              break;
            }
          }
        }
      } catch (_) {}
      if (catalogId != null) {
        for (final bom in snapshot.boms) {
          if (bom.parentCatalogId == catalogId &&
              bom.status == BomStatus.active) {
            if (recipe == null || bom.updatedAt.isAfter(recipe.updatedAt)) {
              recipe = bom;
            }
          }
        }
      }
    }

    if (recipe == null) {
      for (final bom in snapshot.boms) {
        if (bom.status != BomStatus.active) continue;
        final parent = snapshot.item(bom.parentItemId);
        if (parent != null && parent.name.trim().toLowerCase() == key) {
          if (recipe == null || bom.updatedAt.isAfter(recipe.updatedAt)) {
            recipe = bom;
          }
        }
      }
    }
    if (recipe == null) return null;
    return _ActiveRecipe(recipe: recipe, snapshot: snapshot);
  }

  List<WorkOrderMaterialNeed> _needsForWorkOrder(WorkOrderModel order) {
    final active = _activeRecipeForProduct(order.productName);
    if (active == null) return const [];
    final issues = sl.isRegistered<FloorEventsService>()
        ? sl<FloorEventsService>()
              .materialIssues(workOrderId: order.id)
              .map(
                (e) => (
                  itemId: e.itemId,
                  itemName: e.itemName,
                  quantity: e.quantity,
                ),
              )
        : const <({String? itemId, String itemName, double quantity})>[];
    return computeWorkOrderMaterialNeeds(
      recipe: active.recipe,
      targetQuantity: order.targetQuantity,
      snapshot: active.snapshot,
      issues: issues,
    );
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
            RolePageGuide(
              role: UserRole.ppic,
              route: AppRoutes.ppic,
              steps: [
                CoachmarkStep(
                  title: 'Pilih demand/produk',
                  body: 'Pilih SO pending atau produk dari katalog admin (barcode otomatis).',
                  key: _demandKey,
                ),
                CoachmarkStep(
                  title: 'Isi rencana',
                  body: 'Isi qty/line dan pastikan produk dari katalog.',
                  key: _formKey,
                ),
                CoachmarkStep(
                  title: 'MRP / PR / WO',
                  body: 'Jalankan MRP, buat PR bila kurang, lalu buat WO saat stok cukup.',
                  key: _actionKey,
                ),
              ],
            ),
            const SopChecklistCard(role: UserRole.ppic),
            const SizedBox(height: 16),
            Container(
              key: _demandKey,
              child: Text(
                'Demand pending planning',
                style: Theme.of(context).textTheme.titleMedium,
              ),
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
              key: _formKey,
              controller: _woNumber,
              decoration: const InputDecoration(
                labelText: 'Nomor WO (opsional)',
                hintText: 'Kosongkan untuk nomor otomatis',
              ),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey(
                'ppic-product-${_product.text}-${_catalogProducts.length}',
              ),
              value: _catalogForName(_product.text)?.id,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Produk (dari katalog admin)',
              ),
              items: [
                for (final product in _catalogProducts)
                  DropdownMenuItem<String>(
                    value: product.id,
                    child: Text(
                      '${product.name} · ${product.barcode}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) {
                CatalogProduct? selected;
                for (final product in _catalogProducts) {
                  if (product.id == id) {
                    selected = product;
                    break;
                  }
                }
                _selectCatalogProduct(selected);
              },
            ),
            if (_product.text.trim().isNotEmpty &&
                _catalogForName(_product.text) == null)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Produk ini belum terdaftar di katalog admin. Minta admin mendaftarkan barcode dulu.',
                  style: TextStyle(color: AppColors.rose, fontSize: 12),
                ),
              ),
            TextField(
              controller: _qty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Qty'),
            ),
            TextField(
              controller: _barcode,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Barcode produk (otomatis dari katalog)',
                helperText: 'Barcode didaftarkan oleh admin.',
              ),
            ),
            TextField(
              controller: _line,
              decoration: const InputDecoration(labelText: 'Lini / mesin'),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.rose)),
            const SizedBox(height: 8),
            Wrap(
              key: _actionKey,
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
                  onPressed: _canCreateWo ? _createWo : null,
                  child: const Text('Buat WO'),
                ),
              ],
            ),
            if (!_canCreateWo)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _mrp == null || !_mrpMatchesCurrentInput()
                      ? 'Jalankan MRP Run untuk produk & qty ini sebelum membuat WO.'
                      : 'WO diblokir: stok/bahan di tangan tidak memenuhi demand (${_mrp!.onHandShortages.length} item). Penuhi stok dulu.',
                  style: const TextStyle(color: AppColors.rose, fontSize: 12),
                ),
              ),
            if (_mrp != null) ...[
              const SizedBox(height: 12),
              Text(
                'MRP ${_mrp!.productName}: ${_mrp!.onHandShortages.length} shortage stok tangan / ${_mrp!.shortages.length} shortage net',
              ),
              for (final line in _mrp!.lines)
                Text(
                  '${line.itemName}: need ${line.requiredQty} ${line.unit} '
                  '(on-hand ${line.onHand}, on-order ${line.onOrder})'
                  '${line.isOnHandShort ? ' · SHORT stok tangan ${line.onHandShortfall}' : ''}'
                  '${!line.isOnHandShort && line.isShort ? ' · SHORT net ${line.shortfall} (on-order belum diterima)' : ''}',
                  style: TextStyle(
                    color: line.isOnHandShort
                        ? AppColors.rose
                        : (line.isShort ? Colors.orange : AppColors.textMuted),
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
            const SizedBox(height: 24),
            Text(
              'Kebutuhan material WO aktif (produksi)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'Net kebutuhan = gross BOM - sudah dipenuhi (issue/kitting terkonfirmasi saat potong stok).',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            if (_activeWorkOrders.isEmpty)
              const Text(
                'Belum ada WO aktif produksi.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              )
            else
              for (final wo in _activeWorkOrders)
                Builder(
                  builder: (context) {
                    final needs = _needsForWorkOrder(wo);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${wo.woNumber} · ${wo.productName}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Target ${wo.targetQuantity} pcs · ${wo.status.storageValue}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (needs.isEmpty)
                              const Text(
                                'BOM aktif / kebutuhan material tidak ditemukan.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              )
                            else
                              for (final need in needs)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '${need.itemName}: gross ${need.grossRequired.format()} ${need.unit} · '
                                    'dipenuhi ${need.issuedQty.format()} ${need.unit} · '
                                    'sisa ${need.remainingRequired.format()} ${need.unit} · '
                                    'stok ${need.onHand.format()} ${need.unit}'
                                    '${need.isShort ? ' · KURANG ${need.shortage.format()} ${need.unit}' : ' · cukup'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: need.isShort
                                          ? AppColors.rose
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}

class _ActiveRecipe {
  const _ActiveRecipe({required this.recipe, required this.snapshot});
  final BillOfMaterials recipe;
  final BomSnapshot snapshot;
}
