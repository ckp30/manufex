import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/data/services/company_field_store.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';
import 'package:manufex/features/bom/domain/bom_calculator.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/presentation/bom_copy.dart';
import 'package:manufex/features/bom/presentation/bom_master_dialogs.dart';
import 'package:manufex/features/bom/presentation/bom_widgets.dart';

class BomEditorPage extends StatefulWidget {
  const BomEditorPage({
    this.bomId,
    this.directory,
    this.field,
    this.catalogProducts,
    super.key,
  });

  final String? bomId;
  final BomDirectory? directory;
  final CompanyFieldStore? field;
  final List<CatalogProduct>? catalogProducts;

  @override
  State<BomEditorPage> createState() => _BomEditorPageState();
}

class _BomEditorPageState extends State<BomEditorPage> {
  late final BomDirectory _directory = widget.directory ?? sl<BomDirectory>();
  late final CompanyFieldStore _field =
      widget.field ??
      (sl.isRegistered<CompanyFieldStore>()
          ? sl<CompanyFieldStore>()
          : CompanyFieldStore());
  late var _sector = _field.read();
  final _code = TextEditingController();
  final _version = TextEditingController(text: '1.0');
  final _base = TextEditingController(text: '1');
  final _order = TextEditingController(text: '1');
  final _notes = TextEditingController();
  final _lineQty = TextEditingController();
  final _lineScrap = TextEditingController(text: '0');
  final _linePhase = TextEditingController();

  String? _id;
  String? _parentId;
  var _parentCatalogId = '';
  String? _baseUomId;
  String? _orderUomId;
  String? _lineItemId;
  String? _lineUomId;
  var _status = BomStatus.draft;
  var _level = 1;
  var _editing = -1;
  var _locked = false;
  var _missing = false;
  var _ready = false;
  var _saving = false;
  var _codeTouched = false;
  var _versionTouched = false;
  var _orderTouched = false;
  List<BomLine> _lines = const [];
  List<BomIssue> _issues = const [];
  BomResult? _result;
  StreamSubscription<void>? _directoryChanges;

  @override
  void initState() {
    super.initState();
    _id = widget.bomId;
    _directoryChanges = _directory.changes.listen((_) {
      if (!mounted || !_ready) return;
      _recalculate();
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    unawaited(_directoryChanges?.cancel());
    _code.dispose();
    _version.dispose();
    _base.dispose();
    _order.dispose();
    _notes.dispose();
    _lineQty.dispose();
    _lineScrap.dispose();
    _linePhase.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _directory.ensureStandardUnits();
    final existing = _id == null ? null : _directory.bom(_id!);
    if (!mounted) return;
    if (_id != null && existing == null) {
      setState(() {
        _missing = true;
        _ready = true;
      });
      return;
    }
    if (existing != null) {
      _apply(existing);
    } else {
      _code.text = _directory.nextBomCode();
      _version.text = '1.0';
    }
    setState(() => _ready = true);
    _recalculate();
  }

  void _apply(BillOfMaterials recipe) {
    _id = recipe.id;
    _code.text = recipe.code;
    _version.text = recipe.version;
    _base.text = recipe.baseQuantity.format();
    _order.text = (recipe.orderQuantity ?? recipe.baseQuantity).format();
    _notes.text = recipe.notes;
    _parentId = recipe.parentItemId;
    _parentCatalogId = recipe.parentCatalogId;
    _baseUomId = recipe.baseUomId;
    _orderUomId = recipe.orderUomId.isEmpty
        ? recipe.baseUomId
        : recipe.orderUomId;
    _orderTouched = recipe.orderQuantity != null;
    _status = recipe.status;
    _lines = [...recipe.lines];
    _locked = recipe.isLocked;
    _codeTouched = true;
    _versionTouched = true;
  }

  List<InventoryItem> get _items => _directory.items();

  List<CatalogProduct> get _catalogProducts {
    final given = widget.catalogProducts;
    if (given != null) return given;
    if (!sl.isRegistered<CatalogService>()) return const [];
    return sl<CatalogService>().list();
  }

  CatalogProduct? _catalogProduct(String id) {
    for (final product in _catalogProducts) {
      if (product.id == id) return product;
    }
    return null;
  }

  List<UnitOfMeasure> get _units => _directory.units();

  InventoryItem? _findItem(String? id) {
    if (id == null) return null;
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  UnitOfMeasure? _findUnit(String? id) {
    if (id == null) return null;
    for (final unit in _units) {
      if (unit.id == id) return unit;
    }
    return null;
  }

  List<UnitOfMeasure> _sameDimension(String? uomId) {
    final unit = _findUnit(uomId);
    if (unit == null) return const [];
    return _units.where((item) => item.dimension == unit.dimension).toList();
  }

  BomInput _input() {
    return BomInput(
      id: _id,
      code: _code.text,
      parentItemId: _parentCatalogId.isEmpty ? (_parentId ?? '') : '',
      parentCatalogId: _parentCatalogId,
      version: _version.text,
      baseQuantity: ScaledQuantity.tryParse(_base.text) ?? ScaledQuantity.zero,
      baseUomId: _baseUomId ?? '',
      orderQuantity:
          ScaledQuantity.tryParse(_order.text) ?? ScaledQuantity.zero,
      orderUomId: _orderUomId ?? _baseUomId ?? '',
      status: _status,
      notes: _notes.text,
      lines: _lines,
    );
  }

  void _recalculate() {
    final order = ScaledQuantity.tryParse(_order.text);
    final result = order == null
        ? BomResult.failed(const BomIssue('order_quantity_invalid'))
        : _directory.preview(
            input: _input(),
            orderQuantity: order,
            orderUomId: _orderUomId ?? _baseUomId ?? '',
          );
    setState(() => _result = result);
  }

  Future<void> _pickParent() async {
    if (_locked) return;
    final copy = BomCopy.of(context);
    final options = _catalogProducts;
    final selected = await showBomPicker<CatalogProduct>(
      context: context,
      title: copy.parent,
      options: options,
      label: (product) => '${product.name} · ${product.barcode}',
      emptyLabel: options.isEmpty ? copy.parentListEmpty : null,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _parentCatalogId = selected.id;
      _parentId = '';
      if (_baseUomId == null) {
        _baseUomId = _findUnit('pcs')?.id ?? _units.firstOrNull?.id;
        _orderUomId = _baseUomId;
      }
      if (!_codeTouched) {
        _code.text = _directory.nextBomCode(parentCatalogId: selected.id);
      }
      if (!_versionTouched) {
        _version.text = _directory.nextVersion(selected.id);
      }
      _lines = _lines.where((line) => line.itemId != selected.id).toList();
    });
    _recalculate();
  }

  Future<void> _pickUnit({
    required List<UnitOfMeasure> options,
    required String title,
    required ValueChanged<String> onPicked,
  }) async {
    if (_locked || options.isEmpty) return;
    final copy = BomCopy.of(context);
    final selected = await showBomPicker<UnitOfMeasure>(
      context: context,
      title: title,
      options: options,
      label: (unit) => '${unit.code} · ${unit.name(copy.indonesian)}',
    );
    if (selected == null) return;
    onPicked(selected.id);
    _recalculate();
  }

  Future<void> _pickLineItem() async {
    if (_locked) return;
    final copy = BomCopy.of(context);
    final options = _items.where((item) {
      return item.id != _parentId && (item.active || item.id == _lineItemId);
    }).toList();
    final selected = await showBomPicker<InventoryItem>(
      context: context,
      title: copy.component,
      options: options,
      label: (item) => '${item.code} · ${item.name}',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _lineItemId = selected.id;
      _lineUomId = selected.baseUomId;
      if (_lineScrap.text.trim().isEmpty || _lineScrap.text.trim() == '0') {
        final scrap = suggestedScrap(_sector);
        if (scrap != null) _lineScrap.text = scrap;
      }
    });
  }

  Future<void> _saveShortageNote(BomResult result) async {
    final id = _id;
    final catalog = _catalogProduct(_parentCatalogId);
    if (id == null || catalog == null) return;
    final copy = BomCopy.of(context);
    final unit = _findUnit(_orderUomId);
    final note = copy.demandNote(
      product: catalog.name,
      quantity: _order.text.trim(),
      unit: unit?.code ?? '',
      demand: copy.orderQuantity,
      shortages: [
        for (final gap in result.shortages)
          copy.shortageLine(
            gap.code,
            gap.short.format(decimalComma: copy.indonesian),
            gap.uomCode,
          ),
      ],
    );
    await _directory.recordDemandNote(id, note);
    if (!mounted) return;
    setState(() => _notes.text = note);
  }

  Future<void> _setSector(ManufacturingSector sector) async {
    await _field.save(sector);
    if (!mounted) return;
    setState(() => _sector = sector);
  }

  void _commitLine() {
    final item = _findItem(_lineItemId);
    final quantity = ScaledQuantity.tryParse(_lineQty.text);
    final scrap = ScaledQuantity.tryParse(
      _lineScrap.text.trim().isEmpty ? '0' : _lineScrap.text,
    );
    final issues = <BomIssue>[];
    if (item == null) issues.add(const BomIssue('line_item_missing'));
    if (quantity == null || !quantity.isPositive) {
      issues.add(BomIssue('line_quantity_invalid', subject: item?.code ?? ''));
    }
    if (_lineUomId == null) {
      issues.add(BomIssue('line_uom_missing', subject: item?.code ?? ''));
    }
    if (scrap == null ||
        scrap.isNegative ||
        scrap.compareTo(ScaledQuantity.hundred) > 0) {
      issues.add(BomIssue('line_scrap_invalid', subject: item?.code ?? ''));
    }
    if (issues.isNotEmpty) {
      setState(() => _issues = issues);
      return;
    }
    final line = BomLine(
      id: _editing >= 0 ? _lines[_editing].id : '',
      itemId: item!.id,
      quantity: quantity!,
      uomId: _lineUomId!,
      level: _level,
      scrapPercent: scrap!,
      phase: _linePhase.text.trim(),
      position: _editing >= 0 ? _lines[_editing].position : _lines.length,
    );
    setState(() {
      final next = [..._lines];
      if (_editing >= 0) {
        next[_editing] = line;
      } else {
        next.add(line);
      }
      _lines = next;
      _editing = -1;
      _lineItemId = null;
      _lineUomId = null;
      _lineQty.clear();
      _linePhase.clear();
      _lineScrap.text = '0';
      _issues = const [];
    });
    _recalculate();
  }

  void _editLine(int index) {
    if (_locked) return;
    final line = _lines[index];
    setState(() {
      _editing = index;
      _lineItemId = line.itemId;
      _lineUomId = line.uomId;
      _lineQty.text = line.quantity.format();
      _lineScrap.text = line.scrapPercent.format();
      _linePhase.text = line.phase;
      _level = line.level;
    });
  }

  void _removeLine(int index) {
    if (_locked) return;
    setState(() {
      final next = [..._lines]..removeAt(index);
      _lines = next;
      if (_editing == index) {
        _editing = -1;
      } else if (_editing > index) {
        _editing -= 1;
      }
    });
    _recalculate();
  }

  void _moveLine(int index, int delta) {
    if (_locked) return;
    final target = index + delta;
    if (target < 0 || target >= _lines.length) return;
    setState(() {
      final next = [..._lines];
      final line = next.removeAt(index);
      next.insert(target, line);
      _lines = next;
      _editing = -1;
    });
    _recalculate();
  }

  Future<void> _save() async {
    if (_locked || _saving) return;
    final issues = _directory.inspectBom(_input());
    if (issues.isNotEmpty) {
      setState(() => _issues = issues);
      return;
    }
    setState(() {
      _saving = true;
      _issues = const [];
    });
    try {
      await _directory.saveBom(_input());
      if (!mounted) return;
      context.pop(true);
    } on CacheException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _issues = [BomIssue(error.message)];
      });
    }
  }

  Future<void> _revise() async {
    final id = _id;
    if (id == null || _saving) return;
    setState(() => _saving = true);
    try {
      final created = await _directory.revise(id);
      if (!mounted) return;
      context.pushReplacement(
        '${AppRoutes.bomEditor}?id=${Uri.encodeQueryComponent(created.id)}',
      );
    } on CacheException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _issues = [BomIssue(error.message)];
      });
    }
  }

  Future<void> _deprecate() async {
    final id = _id;
    if (id == null) return;
    await _directory.deprecate(id);
    if (!mounted) return;
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(_code.text.isEmpty ? copy.addFormula : _code.text),
          actions: [
            if (_ready && !_missing && _locked && _status == BomStatus.active)
              TextButton(
                onPressed: _saving ? null : _deprecate,
                child: Text(copy.deprecate),
              ),
            if (_ready && !_missing && _locked)
              TextButton(
                onPressed: _saving ? null : _revise,
                child: Text(copy.revise),
              ),
            if (_ready && !_missing && !_locked)
              TextButton(
                key: const Key('bom-save'),
                onPressed: _saving ? null : _save,
                child: Text(copy.save),
              ),
          ],
        ),
        body: !_ready
            ? const Center(child: CircularProgressIndicator())
            : _missing
            ? Center(child: Text(copy.missingFormula))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  if (_locked) ...[
                    Text(
                      copy.lockedNote,
                      style: const TextStyle(color: AppColors.amber),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _header(copy),
                  const SizedBox(height: 16),
                  BomIssueList(
                    messages: [for (final issue in _issues) copy.issue(issue)],
                  ),
                  Text(
                    copy.lines,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    copy.quantityBasis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_lines.isEmpty)
                    Text(
                      copy.needsEmpty,
                      style: const TextStyle(color: AppColors.textFaint),
                    )
                  else
                    for (var index = 0; index < _lines.length; index++)
                      _LineTile(
                        line: _lines[index],
                        item: _findItem(_lines[index].itemId),
                        unit: _findUnit(_lines[index].uomId),
                        locked: _locked,
                        onEdit: () => _editLine(index),
                        onDelete: () => _removeLine(index),
                        onUp: () => _moveLine(index, -1),
                        onDown: () => _moveLine(index, 1),
                      ),
                  if (!_locked) ...[const SizedBox(height: 8), _lineForm(copy)],
                  const SizedBox(height: 16),
                  _preview(copy),
                ],
              ),
      ),
    );
  }

  Widget _header(BomCopy copy) {
    final catalog = _catalogProduct(_parentCatalogId);
    final parent = _findItem(_parentId);
    final parentLabel = catalog != null
        ? '${catalog.name} · ${catalog.barcode}'
        : parent == null
        ? copy.chooseParent
        : '${parent.code} · ${parent.name}';
    final baseUnit = _findUnit(_baseUomId);
    final presets = basePresets(_sector);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: bomCard(tone: AppColors.indigo),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProductionFieldPicker(value: _sector, onChanged: _setSector),
          const SizedBox(height: 8),
          Text(
            copy.sectorHint(_sector),
            style: const TextStyle(color: AppColors.textMuted, height: 1.35),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            enabled: !_locked,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) {
              _codeTouched = true;
              setState(() {});
            },
            decoration: InputDecoration(labelText: copy.code),
          ),
          const SizedBox(height: 12),
          BomChoice(
            label: copy.parent,
            value: parentLabel,
            onTap: _locked ? null : _pickParent,
          ),
          if (catalog == null && parent == null) ...[
            const SizedBox(height: 8),
            Text(
              copy.noParentYet,
              style: const TextStyle(color: AppColors.textMuted, height: 1.35),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _version,
            enabled: !_locked,
            onChanged: (_) => _versionTouched = true,
            decoration: InputDecoration(labelText: copy.version),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('bom-base-qty'),
            controller: _base,
            enabled: !_locked,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (!_orderTouched) _order.text = _base.text;
              _recalculate();
            },
            decoration: InputDecoration(labelText: copy.baseQuantity),
          ),
          BomReadback(text: _base.text),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final preset in presets)
                ActionChip(
                  label: Text(preset),
                  onPressed: _locked
                      ? null
                      : () {
                          _base.text = preset;
                          if (!_orderTouched) _order.text = preset;
                          _recalculate();
                        },
                ),
            ],
          ),
          const SizedBox(height: 12),
          BomChoice(
            label: copy.unit,
            value: baseUnit == null
                ? copy.unit
                : '${baseUnit.code} · ${baseUnit.name(copy.indonesian)}',
            onTap: _locked
                ? null
                : () => _pickUnit(
                    options: _units,
                    title: copy.unit,
                    onPicked: (id) => setState(() {
                      _baseUomId = id;
                      _orderUomId ??= id;
                    }),
                  ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _locked
                  ? null
                  : () =>
                        showUnitDialog(context: context, directory: _directory),
              child: Text(copy.newUnit),
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              for (final status in BomStatus.values)
                ChoiceChip(
                  label: Text(copy.statusLabel(status)),
                  selected: _status == status,
                  onSelected: _locked
                      ? null
                      : (_) {
                          setState(() => _status = status);
                          _recalculate();
                        },
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            enabled: !_locked,
            decoration: InputDecoration(labelText: copy.notes),
          ),
          if (parent != null) ...[
            const SizedBox(height: 12),
            Text(
              copy.recipeSentence(
                _base.text.trim().isEmpty ? '—' : _base.text.trim(),
                baseUnit?.code ?? '',
                parent.name,
              ),
              style: const TextStyle(
                color: AppColors.mint,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            copy.decimalHint,
            style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _lineForm(BomCopy copy) {
    final item = _findItem(_lineItemId);
    final unit = _findUnit(_lineUomId);
    final suggestion = suggestedScrap(_sector);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: bomCard(tone: AppColors.mint),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BomChoice(
            label: copy.component,
            value: item == null
                ? copy.chooseComponent
                : '${item.code} · ${item.name}',
            onTap: _pickLineItem,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('bom-line-qty'),
            controller: _lineQty,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: copy.quantity),
          ),
          BomReadback(text: _lineQty.text),
          const SizedBox(height: 12),
          BomChoice(
            label: copy.unit,
            value: unit == null
                ? copy.unit
                : '${unit.code} · ${unit.name(copy.indonesian)}',
            onTap: item == null
                ? null
                : () => _pickUnit(
                    options: _sameDimension(item.baseUomId),
                    title: copy.unit,
                    onPicked: (id) => setState(() => _lineUomId = id),
                  ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              IconButton(
                onPressed: _level <= 1
                    ? null
                    : () => setState(() => _level -= 1),
                icon: const Icon(Icons.remove),
              ),
              Text(
                '${copy.level} $_level',
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                onPressed: _level >= 20
                    ? null
                    : () => setState(() => _level += 1),
                icon: const Icon(Icons.add),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const Key('bom-line-scrap'),
                  controller: _lineScrap,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: copy.scrap),
                ),
              ),
            ],
          ),
          if (suggestion != null)
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                label: Text(copy.scrapSuggestion(suggestion)),
                onPressed: () => setState(() => _lineScrap.text = suggestion),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _linePhase,
            decoration: InputDecoration(
              labelText: copy.phase,
              hintText: copy.phaseHint,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            copy.lineBasis,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('bom-add-line'),
            onPressed: _commitLine,
            icon: Icon(_editing >= 0 ? Icons.check : Icons.add),
            label: Text(_editing >= 0 ? copy.saveLine : copy.addLine),
          ),
        ],
      ),
    );
  }

  Widget _preview(BomCopy copy) {
    final result = _result;
    final orderUnit = _findUnit(_orderUomId);
    return Container(
      key: const Key('bom-need-list'),
      padding: const EdgeInsets.all(14),
      decoration: bomCard(tone: AppColors.amber),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            copy.needsTitle,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('bom-order-qty'),
            controller: _order,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              _orderTouched = true;
              _recalculate();
            },
            decoration: InputDecoration(labelText: copy.orderQuantity),
          ),
          BomReadback(text: _order.text),
          const SizedBox(height: 8),
          BomChoice(
            label: copy.unit,
            value: orderUnit == null
                ? copy.unit
                : '${orderUnit.code} · ${orderUnit.name(copy.indonesian)}',
            onTap: () => _pickUnit(
              options: _sameDimension(_baseUomId),
              title: copy.unit,
              onPicked: (id) => setState(() => _orderUomId = id),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            copy.scrapIncluded,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          if (result == null)
            const SizedBox.shrink()
          else if (!result.ok)
            BomIssueList(
              messages: [for (final issue in result.issues) copy.issue(issue)],
            )
          else if (result.needs.isEmpty)
            Text(
              copy.needsEmpty,
              style: const TextStyle(color: AppColors.textMuted),
            )
          else ...[
            for (final need in result.needs)
              if (!result.shortages.any((gap) => gap.itemId == need.itemId))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${need.code} · ${need.name} · ${need.quantity.format(decimalComma: copy.indonesian)} ${need.uomCode}',
                    key: Key('bom-need-${need.code}'),
                    style: const TextStyle(
                      color: AppColors.mint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            for (final gap in result.shortages)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  copy.shortageLine(
                    gap.code,
                    gap.short.format(decimalComma: copy.indonesian),
                    gap.uomCode,
                  ),
                  key: Key('bom-short-${gap.code}'),
                  style: const TextStyle(
                    color: AppColors.rose,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (result.shortages.isEmpty)
              Text(
                copy.stockCovers,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _id == null
                      ? null
                      : () => _saveShortageNote(result),
                  child: Text(copy.saveShortageNote),
                ),
              ),
          ],
          if (result != null && result.warnings.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final warning in result.warnings)
              Text(
                _warning(copy, warning),
                style: const TextStyle(color: AppColors.amber, fontSize: 13),
              ),
          ],
          if (result != null && result.tree.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final node in result.tree) _node(copy, node, 0),
          ],
        ],
      ),
    );
  }

  Widget _node(BomCopy copy, BomNode node, int depth) {
    return Padding(
      padding: EdgeInsets.only(left: depth * 12, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'L${node.level} ${node.code} · ${node.gross.format(decimalComma: copy.indonesian)} ${node.uomCode} · ${copy.roleLabel(node.role)}',
            style: const TextStyle(color: AppColors.text),
          ),
          for (final child in node.children) _node(copy, child, depth + 1),
        ],
      ),
    );
  }

  String _warning(BomCopy copy, BomWarning warning) {
    final subject = warning.subject;
    return switch (warning.code) {
      'draft_not_exploded' =>
        copy.indonesian
            ? '$subject punya formula draf. Bahan penyusunnya belum dihitung sampai formula itu aktif.'
            : '$subject has a draft formula. Its components are not counted until that formula is active.',
      'multiple_active' =>
        copy.indonesian
            ? '$subject punya lebih dari satu formula aktif. Yang terbaru yang dipakai.'
            : '$subject has more than one active formula. The latest one is used.',
      _ => warning.code,
    };
  }
}

ScaledQuantity _gross(BomLine line) {
  try {
    return line.quantity.withScrap(line.scrapPercent);
  } on QuantityOverflow {
    return line.quantity;
  }
}

class _LineTile extends StatelessWidget {
  const _LineTile({
    required this.line,
    required this.item,
    required this.unit,
    required this.locked,
    required this.onEdit,
    required this.onDelete,
    required this.onUp,
    required this.onDown,
  });

  final BomLine line;
  final InventoryItem? item;
  final UnitOfMeasure? unit;
  final bool locked;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onUp;
  final VoidCallback onDown;

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final gross = _gross(line);
    final code = item?.code ?? line.itemId;
    final name = item?.name ?? '';
    final phase = line.phase.isEmpty ? '' : ' · ${line.phase}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: bomCard(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'L${line.level}  $code · $name',
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${line.quantity.format(decimalComma: copy.indonesian)} ${unit?.code ?? ''} · ${copy.scrap} ${line.scrapPercent.format(decimalComma: copy.indonesian)}$phase',
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              '${copy.grossForBase}: ${gross.format(decimalComma: copy.indonesian)} ${unit?.code ?? ''}',
              style: const TextStyle(
                color: AppColors.mint,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (!locked)
              Row(
                children: [
                  IconButton(
                    onPressed: onUp,
                    icon: const Icon(Icons.arrow_upward, size: 18),
                  ),
                  IconButton(
                    onPressed: onDown,
                    icon: const Icon(Icons.arrow_downward, size: 18),
                  ),
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.rose,
                      size: 18,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
