import 'dart:async';

import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/app/widgets/role_page_guide.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/features/auth/presentation/widgets/profile_sheet.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/presentation/bom_copy.dart';
import 'package:manufex/features/bom/presentation/bom_master_dialogs.dart';
import 'package:manufex/features/bom/presentation/inventory_widgets.dart';
import 'package:manufex/features/bom/presentation/pages/inventory_detail_page.dart';

final _inventoryStockKey = GlobalKey();
final _inventoryCatalogKey = GlobalKey();
final _inventoryAttentionKey = GlobalKey();

/// Inventory home, adapted from the inventory project's shell:
/// a dashboard, a catalog, and a change history.
class InventoryPage extends StatefulWidget {
  const InventoryPage({this.directory, super.key});

  final BomDirectory? directory;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  late final BomDirectory _directory = widget.directory ?? sl<BomDirectory>();
  List<InventoryItem> _items = const [];
  List<UnitOfMeasure> _units = const [];
  StreamSubscription<void>? _changes;
  var _index = 0;

  @override
  void initState() {
    super.initState();
    _changes = _directory.changes.listen((_) => _read());
    unawaited(_open());
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  Future<void> _open() async {
    await _directory.ensureStandardUnits();
    if (!mounted) return;
    _read();
  }

  void _read() {
    if (!mounted) return;
    setState(() {
      _items = _directory.items();
      _units = _directory.units();
    });
  }

  String _unitCode(String id) {
    for (final unit in _units) {
      if (unit.id == id) return unit.code;
    }
    return '';
  }

  Future<void> _add() {
    return showInventoryItemDialog(context: context, directory: _directory);
  }

  void _openDetail(InventoryItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            InventoryDetailPage(directory: _directory, itemId: item.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: FloatingActionButton(
          tooltip: copy.addMaterial,
          onPressed: _add,
          child: const Icon(Icons.add_rounded, size: 28),
        ),
        bottomNavigationBar: BottomAppBar(
          color: AppColors.surface.withValues(alpha: 0.94),
          surfaceTintColor: Colors.transparent,
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          height: 72,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.space_dashboard_rounded,
                label: copy.homeTab,
                selected: _index == 0,
                onTap: () => setState(() => _index = 0),
              ),
              _NavItem(
                icon: Icons.grid_view_rounded,
                label: copy.catalogTab,
                selected: _index == 1,
                onTap: () => setState(() => _index = 1),
              ),
              const SizedBox(width: 72),
              _NavItem(
                icon: Icons.history_rounded,
                label: copy.historyTab,
                selected: _index == 2,
                onTap: () => setState(() => _index = 2),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: IndexedStack(
            index: _index,
            children: [
              _Home(
                items: _items,
                unitCode: _unitCode,
                onOpen: _openDetail,
                onCatalog: () => setState(() => _index = 1),
              ),
              _Catalog(
                items: _items,
                unitCode: _unitCode,
                onOpen: _openDetail,
                onAdd: _add,
              ),
              _History(items: _items, unitCode: _unitCode, onOpen: _openDetail),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.mint : AppColors.textFaint;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({
    required this.items,
    required this.unitCode,
    required this.onOpen,
    required this.onCatalog,
  });

  final List<InventoryItem> items;
  final String Function(String id) unitCode;
  final ValueChanged<InventoryItem> onOpen;
  final VoidCallback onCatalog;

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final indonesian = Localizations.localeOf(context).languageCode == 'id';
    final empty = items.where((item) => item.stock.isZero).toList();
    final materials = items
        .where((item) => item.category == StockCategory.material)
        .length;
    final supplies = items
        .where((item) => item.category == StockCategory.supplies)
        .length;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        copy.greeting(DateTime.now().hour),
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                    const ProfileAppBarAction(),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  copy.inventoryTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  copy.inventoryLead,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 8),
                RolePageGuide(
                  role: UserRole.inventory,
                  route: AppRoutes.inventory,
                  steps: [
                    CoachmarkStep(
                      title: indonesian ? 'Ringkasan stok' : 'Stock summary',
                      body: indonesian
                          ? 'Pantau jumlah item dan stok yang perlu perhatian di sini.'
                          : 'Monitor item count and stock that needs attention here.',
                      key: _inventoryStockKey,
                    ),
                    CoachmarkStep(
                      title: indonesian ? 'Buka katalog' : 'Open catalog',
                      body: indonesian
                          ? 'Kelola item master dari katalog BOM.'
                          : 'Manage master items from the BOM catalog.',
                      key: _inventoryCatalogKey,
                    ),
                    CoachmarkStep(
                      title: indonesian ? 'Perlu perhatian' : 'Needs attention',
                      body: indonesian
                          ? 'Item dengan stok kosong tampil di bawah ini dan dipakai saat MRP.'
                          : 'Out-of-stock items appear below and are used by MRP.',
                      key: _inventoryAttentionKey,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  key: _inventoryStockKey,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InventoryStatCard(
                        label: copy.itemCount,
                        value: '${items.length}',
                        icon: Icons.inventory_2_rounded,
                        accent: AppColors.mint,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InventoryStatCard(
                        label: copy.outOfStock,
                        value: '${empty.length}',
                        icon: Icons.warning_amber_rounded,
                        accent: AppColors.amber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InventoryStatCard(
                        label: copy.categoryLabel(StockCategory.material),
                        value: '$materials',
                        icon: Icons.inventory_2_rounded,
                        accent: AppColors.indigo,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InventoryStatCard(
                        label: copy.categoryLabel(StockCategory.supplies),
                        value: '$supplies',
                        icon: Icons.handyman_rounded,
                        accent: AppColors.rose,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                InventoryGlassCard(
                  key: _inventoryCatalogKey,
                  onTap: onCatalog,
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.indigo.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.grid_view_rounded,
                          color: AppColors.indigo,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          copy.openCatalog,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_outward_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  copy.needsAttention,
                  key: _inventoryAttentionKey,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (empty.isEmpty)
                  InventoryGlassCard(
                    child: Text(
                      copy.stockHealthy,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (empty.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverList.separated(
              itemCount: empty.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = empty[index];
                return InventoryStockTile(
                  item: item,
                  unitCode: unitCode(item.baseUomId),
                  onTap: () => onOpen(item),
                );
              },
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}

class _Catalog extends StatefulWidget {
  const _Catalog({
    required this.items,
    required this.unitCode,
    required this.onOpen,
    required this.onAdd,
  });

  final List<InventoryItem> items;
  final String Function(String id) unitCode;
  final ValueChanged<InventoryItem> onOpen;
  final VoidCallback onAdd;

  @override
  State<_Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<_Catalog> {
  final _query = TextEditingController();
  StockCategory? _category;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final needle = _query.text.trim().toLowerCase();
    final shown = widget.items.where((item) {
      if (_category != null && item.category != _category) return false;
      if (needle.isEmpty) return true;
      return item.name.toLowerCase().contains(needle) ||
          item.code.toLowerCase().contains(needle);
    }).toList();
    return Column(
      key: const Key('inventory-catalog'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  copy.catalogTab,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: widget.onAdd,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.mintDim,
                  foregroundColor: AppColors.mint,
                ),
                icon: const Icon(Icons.add_rounded),
              ),
              const ProfileAppBarAction(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: TextField(
            controller: _query,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: copy.searchStock,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
        ),
        SizedBox(
          height: 56,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            children: [
              ChoiceChip(
                label: Text(copy.all),
                selected: _category == null,
                onSelected: (_) => setState(() => _category = null),
              ),
              const SizedBox(width: 8),
              for (final category in StockCategory.values) ...[
                ChoiceChip(
                  label: Text(copy.categoryLabel(category)),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      widget.items.isEmpty
                          ? copy.emptyStock
                          : copy.noStockMatch,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = shown[index];
                    return InventoryStockTile(
                      item: item,
                      unitCode: widget.unitCode(item.baseUomId),
                      onTap: () => widget.onOpen(item),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _History extends StatelessWidget {
  const _History({
    required this.items,
    required this.unitCode,
    required this.onOpen,
  });

  final List<InventoryItem> items;
  final String Function(String id) unitCode;
  final ValueChanged<InventoryItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final ordered = [...items]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return Column(
      key: const Key('inventory-history'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  copy.historyTab,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
              ),
              const ProfileAppBarAction(),
            ],
          ),
        ),
        Expanded(
          child: ordered.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: InventoryGlassCard(
                    child: Text(
                      copy.historyEmpty,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        height: 1.45,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                  itemCount: ordered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = ordered[index];
                    return InventoryGlassCard(
                      onTap: () => onOpen(item),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceHigh,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              item.category == StockCategory.supplies
                                  ? Icons.handyman_rounded
                                  : Icons.inventory_2_rounded,
                              color: AppColors.mint,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  copy.stockLine(
                                    item.stock.format(
                                      decimalComma: copy.indonesian,
                                    ),
                                    unitCode(item.baseUomId),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatChangedAt(
                                    item.updatedAt,
                                    copy.indonesian,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textFaint,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
