import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/bom_snapshot.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/production/data/services/floor_events_service.dart';
import 'package:manufex/features/production/data/services/production_floor_service.dart';
import 'package:manufex/features/production/domain/work_order_material_need.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';
import 'package:manufex/features/sop/sop_checklist.dart';

class FloorSopActions extends StatefulWidget {
  const FloorSopActions({required this.view, super.key});

  final ProductionView view;

  @override
  State<FloorSopActions> createState() => _FloorSopActionsState();
}

class _FloorSopActionsState extends State<FloorSopActions> {
  final _qty = TextEditingController(text: '1');
  final _replenishQty = TextEditingController(text: '1');
  final _downtimeReason = TextEditingController(text: 'Breakdown');
  final _downtimeMinutes = TextEditingController(text: '15');
  final _scrapQty = TextEditingController(text: '1');
  final _scrapReason = TextEditingController(text: 'Defect');
  String? _selectedMaterialId;
  String? _message;

  @override
  void dispose() {
    _qty.dispose();
    _replenishQty.dispose();
    _downtimeReason.dispose();
    _downtimeMinutes.dispose();
    _scrapQty.dispose();
    _scrapReason.dispose();
    super.dispose();
  }

  _ActiveRecipe? _activeRecipeForOrder() {
    final order = widget.view.workOrder;
    if (order == null) return null;
    final directory = sl<BomDirectory>();
    final snapshot = directory.snapshot();
    final key = order.productName.trim().toLowerCase();
    if (key.isEmpty) return null;

    // 1) Match by inventory item name (legacy / item-based BOM).
    final parentItems = snapshot.items.values
        .where((item) => item.name.trim().toLowerCase() == key)
        .toList();
    var recipe = parentItems.isEmpty
        ? null
        : snapshot.activeFor(parentItems.first.id);

    // 2) Match by catalog product name -> BOM.parentCatalogId.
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
      } catch (_) {
        // Ignore catalog lookup failures; fallback below.
      }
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

    // 3) Fallback: match BOM by parent item code/name through any item that shares name.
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

  List<_MaterialOption> _activeMaterialsForOrder() {
    final active = _activeRecipeForOrder();
    if (active == null) return const [];
    final recipe = active.recipe;
    final snapshot = active.snapshot;

    final options = <_MaterialOption>[];
    final seen = <String>{};
    for (final line in recipe.lines) {
      final item = snapshot.item(line.itemId);
      if (item == null || item.kind != ItemKind.semiFinished) continue;
      final name = item.name.trim().isNotEmpty
          ? item.name.trim()
          : line.itemId.trim();
      if (name.isEmpty) continue;
      final dedupeKey = line.itemId.isNotEmpty
          ? line.itemId.toLowerCase()
          : name.toLowerCase();
      if (seen.add(dedupeKey)) {
        final unit = snapshot.unit(item.baseUomId)?.code ?? '';
        options.add(
          _MaterialOption(
            itemId: line.itemId,
            name: name,
            stockLabel: '${item.stock.format()} $unit'.trim(),
          ),
        );
      }
    }
    return options;
  }

  List<WorkOrderMaterialNeed> _materialNeedsForOrder() {
    final order = widget.view.workOrder;
    if (order == null) return const [];
    final active = _activeRecipeForOrder();
    if (active == null) return const [];
    final events = sl<FloorEventsService>();
    final issues = events
        .materialIssues(workOrderId: order.id)
        .map(
          (e) => (itemId: e.itemId, itemName: e.itemName, quantity: e.quantity),
        );
    return computeWorkOrderMaterialNeeds(
      recipe: active.recipe,
      targetQuantity: order.targetQuantity,
      snapshot: active.snapshot,
      issues: issues,
    );
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    context.read<ProductionBloc>().add(const ProductionStarted());
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _message = null);
    try {
      await action();
      await _refresh();
      setState(() => _message = 'Saved');
    } on CacheException catch (error) {
      setState(() => _message = error.message);
    } on NotFoundException catch (error) {
      setState(() => _message = error.message);
    } on CapacityException catch (error) {
      setState(() => _message = error.message);
    }
  }

  Future<void> _confirmComplete(
    ProductionFloorService floor,
    String workOrderId,
  ) async {
    final order = widget.view.workOrder;
    if (order == null || !widget.view.targetMet) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tutup work order?'),
        content: Text(
          'WO ${order.woNumber} sudah mencapai target '
          '${widget.view.producedQuantity}/${order.targetQuantity}.\n\n'
          'Tindakan ini menutup WO secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Ya, tutup WO'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => floor.completeWorkOrder(workOrderId));
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.view.workOrder;
    final events = sl<FloorEventsService>();
    final floor = sl<ProductionFloorService>();
    final authState = context.read<AuthBloc>().state;
    final role = authState is AuthAuthenticated
        ? authState.user.role
        : UserRole.operator;
    final isWaterSpider = role == UserRole.waterSpider;
    final showOperatorActions = role == UserRole.operator;
    final showWaterSpiderActions = isWaterSpider;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SopChecklistCard(
          role: isWaterSpider ? UserRole.waterSpider : UserRole.operator,
        ),
        const SizedBox(height: 12),
        if (order != null) ...[
          Text(
            'WO ${order.woNumber} · ${order.status.storageValue}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          if (showOperatorActions) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: order.status.canStart
                    ? () => _run(() async {
                        await floor.startWorkOrder(order.id);
                      })
                    : null,
                child: const Text('Start WO'),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.view.targetMet
                  ? 'Target tercapai (${widget.view.producedQuantity}/'
                        '${order.targetQuantity}). WO bisa ditutup.'
                  : 'Progress ${widget.view.producedQuantity}/'
                        '${order.targetQuantity}. Complete terkunci sampai target '
                        'terpenuhi (juga tertutup otomatis saat scan terakhir).',
              style: TextStyle(
                fontSize: 12,
                color: widget.view.targetMet
                    ? AppColors.mint
                    : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed:
                    order.status != WorkOrderStatus.closed &&
                        widget.view.targetMet
                    ? () => _confirmComplete(floor, order.id)
                    : null,
                child: const Text('Complete WO'),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (showWaterSpiderActions) ...[
            Builder(
              builder: (context) {
                final materials = _activeMaterialsForOrder();
                final materialNeeds = _materialNeedsForOrder();
                _MaterialOption? selected;
                for (final m in materials) {
                  if (m.itemId == _selectedMaterialId) {
                    selected = m;
                    break;
                  }
                }
                final replenishments = events.replenishments(
                  workOrderId: order.id,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Kebutuhan BOM aktif (WO ini)',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Sisa kebutuhan = gross - sudah dipenuhi (issue/kitting terkonfirmasi). '
                      'Stok dipotong saat konfirmasi antar.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (materialNeeds.isEmpty)
                      const Text(
                        'BOM aktif / kebutuhan material untuk WO ini tidak ditemukan.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      )
                    else
                      for (final need in materialNeeds)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  need.itemName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Gross ${need.grossRequired.format()} ${need.unit} · '
                                  'Dipenuhi ${need.issuedQty.format()} ${need.unit} · '
                                  'Sisa ${need.remainingRequired.format()} ${need.unit}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  'Stok ${need.onHand.format()} ${need.unit}'
                                  '${need.isShort ? ' · Kurang ${need.shortage.format()} ${need.unit}' : ' · Cukup'}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: need.isShort
                                        ? AppColors.rose
                                        : AppColors.mint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    const SizedBox(height: 8),
                    Text(
                      'Replenishment / Kitting',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selected?.itemId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Bahan setengah jadi (BOM aktif WO)',
                      ),
                      hint: Text(
                        materials.isEmpty
                            ? 'Tidak ada bahan setengah jadi di BOM WO'
                            : 'Pilih bahan setengah jadi',
                        overflow: TextOverflow.ellipsis,
                      ),
                      items: [
                        for (final m in materials)
                          DropdownMenuItem<String>(
                            value: m.itemId,
                            child: Text(
                              '${m.name} (stok: ${m.stockLabel})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: materials.isEmpty
                          ? null
                          : (value) =>
                                setState(() => _selectedMaterialId = value),
                    ),
                    if (materials.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'BOM aktif untuk produk WO ini belum tersedia / tidak punya bahan setengah jadi.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    TextField(
                      controller: _replenishQty,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Qty request / kitting',
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.tonal(
                            onPressed: selected == null
                                ? null
                                : () => _run(() async {
                                    await events.createReplenishment(
                                      workOrderId: order.id,
                                      itemId: selected!.itemId,
                                      itemName: selected.name,
                                      quantity:
                                          double.tryParse(
                                            _replenishQty.text.trim(),
                                          ) ??
                                          0,
                                    );
                                  }),
                            child: const Text('Buat Permintaan / Kitting'),
                          ),
                          TextButton(
                            onPressed: selected == null
                                ? null
                                : () => _run(() async {
                                    await events.issueMaterial(
                                      workOrderId: order.id,
                                      itemId: selected!.itemId,
                                      itemName: selected.name,
                                      quantity:
                                          double.tryParse(
                                            _replenishQty.text.trim(),
                                          ) ??
                                          0,
                                    );
                                  }),
                            child: const Text('Catat Issue Manual'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (replenishments.isEmpty)
                      const Text(
                        'Belum ada permintaan replenishment/kitting.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      )
                    else
                      for (final req in replenishments.take(10))
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${req.itemName} · qty ${req.quantity}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Status: ${req.status.storageValue}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    if (req.status ==
                                        ReplenishmentStatus.requested)
                                      OutlinedButton(
                                        onPressed: () => _run(() async {
                                          await events
                                              .markReplenishmentPrepared(
                                                req.id,
                                              );
                                        }),
                                        child: const Text('Siapkan / Kitting'),
                                      ),
                                    if (req.status !=
                                        ReplenishmentStatus.delivered)
                                      FilledButton(
                                        onPressed: () => _run(() async {
                                          await events
                                              .confirmReplenishmentDelivery(
                                                req.id,
                                              );
                                        }),
                                        child: const Text(
                                          'Konfirmasi Antar (potong stok)',
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    const Divider(height: 24),
                  ],
                );
              },
            ),
            TextField(
              controller: _downtimeReason,
              decoration: const InputDecoration(labelText: 'Downtime reason'),
            ),
            TextField(
              controller: _downtimeMinutes,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Minutes'),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _run(() async {
                  await events.logDowntime(
                    workOrderId: order.id,
                    reason: _downtimeReason.text,
                    minutes: int.tryParse(_downtimeMinutes.text.trim()) ?? 0,
                  );
                }),
                child: const Text('Log downtime'),
              ),
            ),
            TextField(
              controller: _scrapQty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Scrap qty'),
            ),
            TextField(
              controller: _scrapReason,
              decoration: const InputDecoration(labelText: 'Scrap reason'),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _run(() async {
                  await events.logScrap(
                    workOrderId: order.id,
                    quantity: int.tryParse(_scrapQty.text.trim()) ?? 0,
                    reason: _scrapReason.text,
                  );
                }),
                child: const Text('Log scrap'),
              ),
            ),
            Text(
              'Scrap total: ${events.totalScrap(workOrderId: order.id)} · '
              'Downtime: ${events.totalDowntimeMinutes(workOrderId: order.id)} min · '
              'OEE avail proxy: ${(events.availabilityProxy(plannedMinutes: 480) * 100).toStringAsFixed(0)}%',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ],
        if (_message != null) ...[
          const SizedBox(height: 8),
          Text(_message!, style: const TextStyle(color: AppColors.mint)),
        ],
      ],
    );
  }
}

class _MaterialOption {
  const _MaterialOption({
    required this.itemId,
    required this.name,
    required this.stockLabel,
  });
  final String itemId;
  final String name;
  final String stockLabel;
}

class _ActiveRecipe {
  const _ActiveRecipe({required this.recipe, required this.snapshot});
  final BillOfMaterials recipe;
  final BomSnapshot snapshot;
}
