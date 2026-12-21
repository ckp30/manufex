import 'dart:async';

import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/features/bom/data/datasources/bom_local_services.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/models/unit_of_measure_model.dart';
import 'package:manufex/features/bom/domain/bom_calculator.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/bom_rules.dart';
import 'package:manufex/features/bom/domain/bom_snapshot.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/domain/standard_units.dart';
import 'package:uuid/uuid.dart';

class UnitInput {
  const UnitInput({
    this.id,
    required this.code,
    required this.nameId,
    required this.nameEn,
    required this.dimension,
    required this.factor,
  });

  final String? id;
  final String code;
  final String nameId;
  final String nameEn;
  final MeasureDimension dimension;
  final ScaledQuantity? factor;
}

class ItemInput {
  const ItemInput({
    this.id,
    required this.code,
    required this.name,
    required this.kind,
    this.category = StockCategory.material,
    required this.sector,
    required this.baseUomId,
    required this.description,
    required this.active,
    this.stock = ScaledQuantity.zero,
  });

  final String? id;
  final String code;
  final String name;
  final ItemKind kind;
  final StockCategory category;
  final ManufacturingSector sector;
  final String baseUomId;
  final String description;
  final bool active;
  final ScaledQuantity stock;
}

class BomInput {
  const BomInput({
    this.id,
    required this.code,
    required this.parentItemId,
    this.parentCatalogId = '',
    required this.version,
    required this.baseQuantity,
    required this.baseUomId,
    this.orderQuantity,
    this.orderUomId = '',
    required this.status,
    required this.notes,
    required this.lines,
  });

  final String? id;
  final String code;
  final String parentItemId;
  final String parentCatalogId;
  final String version;
  final ScaledQuantity baseQuantity;
  final String baseUomId;
  final ScaledQuantity? orderQuantity;
  final String orderUomId;
  final BomStatus status;
  final String notes;
  final List<BomLine> lines;
}

class BomDirectory {
  BomDirectory({
    UnitLocalService? units,
    ItemLocalService? items,
    BomLocalService? boms,
    SupabaseCrudSync? sync,
    DateTime Function()? clock,
    Uuid? uuid,
  }) : _units = units ?? UnitLocalService(),
       _items = items ?? ItemLocalService(),
       _boms = boms ?? BomLocalService(),
       _sync = sync,
       _clock = clock ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final UnitLocalService _units;
  final ItemLocalService _items;
  final BomLocalService _boms;
  final SupabaseCrudSync? _sync;
  final DateTime Function() _clock;
  final Uuid _uuid;

  Stream<void> get changes {
    return Stream.multi((listener) {
      final subscriptions = [
        _units.watch().listen((_) => listener.add(null)),
        _items.watch().listen((_) => listener.add(null)),
        _boms.watch().listen((_) => listener.add(null)),
      ];
      listener.onCancel = () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      };
    });
  }

  Future<void> ensureStandardUnits() async {
    final pending = <UnitOfMeasureModel>[];
    for (final standard in StandardUnits.all) {
      final current = _units.getById(standard.id);
      final model = UnitOfMeasureModel.fromEntity(standard);
      if (current == null) {
        pending.add(model);
        continue;
      }
      if (!current.systemDefined) continue;
      if (current.code != model.code ||
          current.nameId != model.nameId ||
          current.nameEn != model.nameEn ||
          current.dimensionIndex != model.dimensionIndex ||
          current.factorUnits != model.factorUnits) {
        pending.add(model);
      }
    }
    if (pending.isEmpty) return;
    await _units.putAll(pending);
  }

  List<UnitOfMeasure> units() {
    final list = _units.getAll().map((item) => item.toEntity()).toList();
    list.sort((a, b) {
      final dimension = a.dimension.index.compareTo(b.dimension.index);
      if (dimension != 0) return dimension;
      return a.factorToBase.compareTo(b.factorToBase);
    });
    return list;
  }

  List<InventoryItem> items() {
    final list = _items.getAll().map((item) => item.toEntity()).toList();
    list.sort((a, b) => a.code.compareTo(b.code));
    return list;
  }

  List<BillOfMaterials> boms() {
    final list = _boms.getAll().map((item) => item.toEntity()).toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  BillOfMaterials? bom(String id) => _boms.getById(id)?.toEntity();

  BomSnapshot snapshot({BillOfMaterials? replace}) {
    final recipes = boms();
    if (replace != null) {
      recipes.removeWhere((recipe) => recipe.id == replace.id);
      recipes.add(replace);
    }
    return BomSnapshot(
      items: {for (final item in items()) item.id: item},
      units: {for (final unit in units()) unit.id: unit},
      boms: recipes,
    );
  }

  List<BomIssue> inspectUnit(UnitInput input) {
    final current = input.id == null ? null : _units.getById(input.id!);
    return BomRules.unit(
      id: input.id,
      code: input.code,
      nameId: input.nameId,
      nameEn: input.nameEn,
      dimension: input.dimension,
      factor: input.factor,
      existing: units(),
      inUse: input.id != null && _unitInUse(input.id!),
      systemDefined: current?.systemDefined ?? false,
    );
  }

  Future<UnitOfMeasure> saveUnit(UnitInput input) async {
    await ensureStandardUnits();
    final issues = inspectUnit(input);
    if (issues.isNotEmpty) throw CacheException(issues.first.code);
    final factor = input.factor;
    if (factor == null) throw const CacheException('unit_factor_invalid');
    final now = _clock();
    final current = input.id == null ? null : _units.getById(input.id!);
    final model = UnitOfMeasureModel(
      id: input.id ?? _uuid.v4(),
      code: input.code.trim().toUpperCase(),
      nameId: input.nameId.trim(),
      nameEn: input.nameEn.trim(),
      dimensionIndex: input.dimension.index,
      factorUnits: factor.units,
      systemDefined: false,
      createdAt: current?.createdAt ?? now,
      updatedAt: now,
    );
    await _units.put(model);
    final sync = _sync;
    if (sync != null) unawaited(sync.sync());
    return model.toEntity();
  }

  Future<void> deleteUnit(String id) async {
    final current = _units.getById(id);
    if (current == null) return;
    if (current.systemDefined) throw const CacheException('unit_system');
    if (_unitInUse(id)) throw const CacheException('unit_in_use');
    final sync = _sync;
    if (sync != null) {
      final result = await sync.deleteNow(SupabaseTables.unitsOfMeasure, id);
      if (result == RemoteWrite.failed) {
        throw const CacheException('The server rejected this delete.');
      }
    }
    await _units.deleteById(id);
  }

  List<BomIssue> inspectItem(ItemInput input) {
    return BomRules.item(
      id: input.id,
      code: input.code,
      name: input.name,
      kind: input.kind,
      baseUomId: input.baseUomId,
      description: input.description,
      active: input.active,
      stock: input.stock,
      units: snapshot().units,
      existing: items(),
      boms: boms(),
    );
  }

  Future<InventoryItem> saveItem(ItemInput input) async {
    await ensureStandardUnits();
    final issues = inspectItem(input);
    if (issues.isNotEmpty) throw CacheException(issues.first.code);
    final now = _clock();
    final current = input.id == null ? null : _items.getById(input.id!);
    final model = InventoryItemModel(
      id: current?.id ?? _uuid.v4(),
      code: input.code.trim().toUpperCase(),
      name: input.name.trim(),
      kindIndex: input.kind.index,
      categoryIndex: input.category.index,
      sectorIndex: input.sector.index,
      baseUomId: input.baseUomId,
      description: input.description.trim(),
      active: input.active,
      stockUnits: input.stock.units,
      createdAt: current?.createdAt ?? now,
      updatedAt: now,
    );
    await _items.put(model);
    final sync = _sync;
    if (sync != null) unawaited(sync.sync());
    return model.toEntity();
  }

  Future<void> deleteItem(String id) async {
    final used = boms().any(
      (recipe) =>
          recipe.parentItemId == id ||
          recipe.lines.any((line) => line.itemId == id),
    );
    if (used) throw const CacheException('item_in_use');
    final sync = _sync;
    if (sync != null) {
      final result = await sync.deleteNow(SupabaseTables.inventoryItems, id);
      if (result == RemoteWrite.failed) {
        throw const CacheException('The server rejected this delete.');
      }
    }
    await _items.deleteById(id);
  }

  Future<InventoryItem> consumeStock({
    required String itemId,
    required double quantity,
  }) async {
    if (quantity <= 0) {
      throw const CacheException('Quantity must be greater than 0.');
    }
    final current = _items.getById(itemId);
    if (current == null) {
      throw const CacheException('Bahan inventory tidak ditemukan.');
    }
    final currentEntity = current.toEntity();
    final requested = ScaledQuantity.tryParse(
      quantity == quantity.roundToDouble()
          ? quantity.toStringAsFixed(0)
          : quantity.toString(),
    );
    if (requested == null || requested.isNegative) {
      throw const CacheException('Jumlah tidak valid.');
    }
    final available = currentEntity.stock;
    if (available.compareTo(requested) < 0) {
      throw CacheException(
        'Stok ${currentEntity.name} tidak cukup. '
        'Tersedia ${available.format()} ${_unitCode(currentEntity.baseUomId)}, '
        'diminta ${requested.format()}.',
      );
    }
    final remaining = available - requested;
    final updated = current.copyWith(
      stockUnits: remaining.units,
      updatedAt: _clock(),
    );
    await _items.put(updated);
    final sync = _sync;
    if (sync != null) unawaited(sync.sync());
    return updated.toEntity();
  }

  String _unitCode(String unitId) {
    final unit = _units.getById(unitId);
    return unit?.code ?? '';
  }

  List<BomIssue> inspectBom(BomInput input) {
    final current = input.id == null ? null : _boms.getById(input.id!);
    if (current != null && current.toEntity().isLocked) {
      return const [BomIssue('locked')];
    }
    final recipe = assemble(input, current: current?.toEntity());
    return BomRules.bom(
      recipe: recipe,
      snapshot: snapshot(replace: recipe),
    );
  }

  Future<BillOfMaterials> saveBom(BomInput input) async {
    await ensureStandardUnits();
    final current = input.id == null ? null : _boms.getById(input.id!);
    if (current != null && current.toEntity().isLocked) {
      throw const CacheException('locked');
    }
    final draft = assemble(input, current: current?.toEntity());
    final issues = BomRules.bom(
      recipe: draft,
      snapshot: snapshot(replace: draft),
    );
    if (issues.isNotEmpty) throw CacheException(issues.first.code);
    final recipe = BillOfMaterials(
      id: current?.id ?? _realId(input.id),
      code: draft.code,
      parentItemId: draft.parentItemId,
      parentCatalogId: draft.parentCatalogId,
      version: draft.version,
      baseQuantity: draft.baseQuantity,
      baseUomId: draft.baseUomId,
      orderQuantity: draft.orderQuantity,
      orderUomId: draft.orderUomId,
      status: draft.status,
      notes: draft.notes,
      lines: [
        for (final line in draft.lines)
          if (line.id.startsWith('pending-'))
            BomLine(
              id: _uuid.v4(),
              itemId: line.itemId,
              quantity: line.quantity,
              uomId: line.uomId,
              level: line.level,
              scrapPercent: line.scrapPercent,
              phase: line.phase,
              position: line.position,
            )
          else
            line,
      ],
      createdAt: draft.createdAt,
      updatedAt: draft.updatedAt,
    );
    final pending = <BillOfMaterialsModel>[
      BillOfMaterialsModel.fromEntity(recipe),
    ];
    if (recipe.status == BomStatus.active) {
      for (final other in _boms.getAll()) {
        if (other.id == recipe.id) continue;
        if (_parentKey(other.toEntity()) != _parentKey(recipe)) continue;
        if (other.statusIndex != BomStatus.active.index) continue;
        pending.add(
          BillOfMaterialsModel.fromEntity(
            other.toEntity().copyWith(
              status: BomStatus.deprecated,
              updatedAt: recipe.updatedAt,
            ),
          ),
        );
      }
    }
    await _boms.putAll(pending);
    final sync = _sync;
    if (sync != null) unawaited(sync.sync());
    return recipe;
  }

  String _realId(String? requested) {
    if (requested == null ||
        requested.isEmpty ||
        requested.startsWith('pending')) {
      return _uuid.v4();
    }
    return requested;
  }

  Future<void> deprecate(String id) async {
    final current = _boms.getById(id)?.toEntity();
    if (current == null || current.status != BomStatus.active) return;
    await _boms.put(
      BillOfMaterialsModel.fromEntity(
        current.copyWith(status: BomStatus.deprecated, updatedAt: _clock()),
      ),
    );
    final sync = _sync;
    if (sync != null) unawaited(sync.sync());
  }

  Future<BillOfMaterials> revise(String id) async {
    final source = _boms.getById(id)?.toEntity();
    if (source == null) throw const CacheException('parent_missing');
    final copy = BomInput(
      code: nextBomCode(
        parentItemId: source.parentItemId,
        parentCatalogId: source.parentCatalogId,
      ),
      parentItemId: source.parentItemId,
      parentCatalogId: source.parentCatalogId,
      version: nextVersion(source.assemblyId),
      baseQuantity: source.baseQuantity,
      baseUomId: source.baseUomId,
      orderQuantity: source.orderQuantity,
      orderUomId: source.orderUomId,
      status: BomStatus.draft,
      notes: source.notes,
      lines: [
        for (final line in source.lines)
          BomLine(
            id: '',
            itemId: line.itemId,
            quantity: line.quantity,
            uomId: line.uomId,
            level: line.level,
            scrapPercent: line.scrapPercent,
            phase: line.phase,
            position: line.position,
          ),
      ],
    );
    return saveBom(copy);
  }

  Future<void> deleteBom(String id) async {
    final current = _boms.getById(id)?.toEntity();
    if (current == null) return;
    if (current.isLocked) throw const CacheException('locked');
    final sync = _sync;
    if (sync != null) {
      final result = await sync.deleteNow(SupabaseTables.billsOfMaterials, id);
      if (result == RemoteWrite.failed) {
        throw const CacheException('The server rejected this delete.');
      }
    }
    await _boms.deleteById(id);
  }

  BomResult preview({
    required BomInput input,
    required ScaledQuantity orderQuantity,
    required String orderUomId,
  }) {
    final current = input.id == null ? null : _boms.getById(input.id!);
    final recipe = assemble(input, current: current?.toEntity());
    return BomCalculator.run(
      recipe: recipe,
      orderQuantity: orderQuantity,
      orderUomId: orderUomId,
      snapshot: snapshot(replace: recipe),
    );
  }

  BillOfMaterials assemble(BomInput input, {BillOfMaterials? current}) {
    final now = _clock();
    final lines = <BomLine>[];
    for (var index = 0; index < input.lines.length; index++) {
      final line = input.lines[index];
      lines.add(
        BomLine(
          id: line.id.isEmpty ? 'pending-$index' : line.id,
          itemId: line.itemId,
          quantity: line.quantity,
          uomId: line.uomId,
          level: line.level,
          scrapPercent: line.scrapPercent,
          phase: line.phase.trim(),
          position: index,
        ),
      );
    }
    return BillOfMaterials(
      id: current?.id ?? input.id ?? 'pending-bom',
      code: input.code.trim().toUpperCase(),
      parentItemId: input.parentItemId,
      parentCatalogId: input.parentCatalogId,
      version: input.version.trim(),
      baseQuantity: input.baseQuantity,
      baseUomId: input.baseUomId,
      orderQuantity: input.orderQuantity,
      orderUomId: input.orderUomId,
      status: input.status,
      notes: input.notes.trim(),
      lines: lines,
      createdAt: current?.createdAt ?? now,
      updatedAt: now,
    );
  }

  String nextItemCode(ManufacturingSector sector, ItemKind kind) {
    final prefix = '${sectorPrefix(sector)}-${kindPrefix(kind)}-';
    return _format(
      prefix,
      _nextSerial(items().map((item) => item.code), prefix),
    );
  }

  Future<void> recordDemandNote(String id, String notes) async {
    final current = _boms.getById(id)?.toEntity();
    if (current == null) throw const CacheException('parent_missing');
    await _boms.put(
      BillOfMaterialsModel.fromEntity(
        current.copyWith(notes: notes.trim(), updatedAt: _clock()),
      ),
    );
  }

  String nextBomCode({String? parentItemId, String parentCatalogId = ''}) {
    final parent = parentItemId == null
        ? null
        : _items.getById(parentItemId)?.toEntity();
    final prefix = parentCatalogId.isNotEmpty
        ? 'BOM-CAT-'
        : switch (parent?.kind) {
            ItemKind.finished => 'BOM-FG-',
            ItemKind.semiFinished => 'BOM-SA-',
            _ => 'BOM-',
          };
    return _format(
      prefix,
      _nextSerial(boms().map((recipe) => recipe.code), prefix),
    );
  }

  String nextVersion(String parentKey) {
    List<int>? best;
    for (final recipe in boms()) {
      if (_parentKey(recipe) != parentKey) continue;
      final parts = _versionParts(recipe.version);
      if (parts == null) continue;
      if (best == null || _versionGreater(parts, best)) best = parts;
    }
    if (best == null) return '1.0';
    final bumped = [...best];
    if (bumped.length == 1) bumped.add(0);
    bumped[bumped.length - 1] = bumped.last + 1;
    if (bumped.last > 9999 && bumped.length > 1) {
      bumped[bumped.length - 2] += 1;
      bumped[bumped.length - 1] = 0;
    }
    return bumped.join('.');
  }

  static String _parentKey(BillOfMaterials recipe) => recipe.assemblyId;

  bool _unitInUse(String id) {
    if (items().any((item) => item.baseUomId == id)) return true;
    for (final recipe in boms()) {
      if (recipe.baseUomId == id) return true;
      if (recipe.lines.any((line) => line.uomId == id)) return true;
    }
    return false;
  }

  static int _nextSerial(Iterable<String> codes, String prefix) {
    final pattern = RegExp(
      '^${RegExp.escape(prefix)}(\\d+)\$',
      caseSensitive: false,
    );
    var maxSerial = 0;
    for (final code in codes) {
      final match = pattern.firstMatch(code.trim());
      final serial = match == null ? null : int.tryParse(match.group(1)!);
      if (serial != null && serial > maxSerial) maxSerial = serial;
    }
    return maxSerial + 1;
  }

  static String _format(String prefix, int serial) {
    return '$prefix${serial.toString().padLeft(3, '0')}';
  }

  static List<int>? _versionParts(String version) {
    if (!BomRules.versionPattern.hasMatch(version.trim())) return null;
    return version.trim().split('.').map(int.parse).toList(growable: false);
  }

  static bool _versionGreater(List<int> left, List<int> right) {
    final length = left.length > right.length ? left.length : right.length;
    for (var index = 0; index < length; index++) {
      final a = index < left.length ? left[index] : 0;
      final b = index < right.length ? right[index] : 0;
      if (a != b) return a > b;
    }
    return false;
  }
}

String sectorPrefix(ManufacturingSector sector) {
  return switch (sector) {
    ManufacturingSector.food => 'FOOD',
    ManufacturingSector.beverage => 'BEV',
    ManufacturingSector.automotive => 'AUTO',
    ManufacturingSector.textile => 'TEX',
    ManufacturingSector.garment => 'GAR',
    ManufacturingSector.footwear => 'FTW',
    ManufacturingSector.furniture => 'FUR',
    ManufacturingSector.electronics => 'ELC',
    ManufacturingSector.general => 'GEN',
  };
}

String kindPrefix(ItemKind kind) {
  return switch (kind) {
    ItemKind.finished => 'FG',
    ItemKind.semiFinished => 'SA',
    ItemKind.raw => 'RM',
    ItemKind.packaging => 'PK',
  };
}
