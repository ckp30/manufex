import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/bom/data/services/company_field_store.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/presentation/bom_copy.dart';
import 'package:manufex/features/bom/presentation/bom_widgets.dart';

Future<bool> showInventoryItemDialog({
  required BuildContext context,
  required BomDirectory directory,
  InventoryItem? item,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => _ItemDialog(directory: directory, item: item),
  );
  return saved ?? false;
}

Future<bool> showUnitDialog({
  required BuildContext context,
  required BomDirectory directory,
  UnitOfMeasure? unit,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => _UnitDialog(directory: directory, unit: unit),
  );
  return saved ?? false;
}

class _ItemDialog extends StatefulWidget {
  const _ItemDialog({required this.directory, this.item});

  final BomDirectory directory;
  final InventoryItem? item;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late final _code = TextEditingController(text: widget.item?.code ?? '');
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _description = TextEditingController(
    text: widget.item?.description ?? '',
  );
  late final _stock = TextEditingController(
    text: widget.item?.stock.format() ?? '0',
  );
  late var _kind = widget.item?.kind ?? ItemKind.finished;
  late var _category = widget.item?.category ?? StockCategory.material;
  late final ManufacturingSector _sector = _companySector();
  late var _active = widget.item?.active ?? true;
  String? _uomId;
  List<BomIssue> _issues = const [];
  var _saving = false;

  ManufacturingSector _companySector() {
    final stored = sl.isRegistered<CompanyFieldStore>()
        ? sl<CompanyFieldStore>().read()
        : ManufacturingSector.general;
    if (stored == ManufacturingSector.general) {
      return widget.item?.sector ?? ManufacturingSector.general;
    }
    return stored;
  }

  @override
  void initState() {
    super.initState();
    _uomId = widget.item?.baseUomId;
    if (widget.item == null && _code.text.isEmpty) {
      _code.text = widget.directory.nextItemCode(_sector, _kind);
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _description.dispose();
    _stock.dispose();
    super.dispose();
  }

  List<UnitOfMeasure> get _units => widget.directory.units();

  Future<void> _pickUnit() async {
    final copy = BomCopy.of(context);
    final selected = await showBomPicker<UnitOfMeasure>(
      context: context,
      title: copy.unit,
      options: _units,
      label: (unit) => '${unit.code} · ${unit.name(copy.indonesian)}',
    );
    if (selected == null) return;
    setState(() => _uomId = selected.id);
  }

  Future<void> _save() async {
    final input = ItemInput(
      id: widget.item?.id,
      code: _code.text,
      name: _name.text,
      kind: _kind,
      category: _category,
      sector: _sector,
      baseUomId: _uomId ?? '',
      description: _description.text,
      active: _active,
      stock:
          ScaledQuantity.tryParse(_stock.text) ?? ScaledQuantity.fromUnits(-1),
    );
    final issues = widget.directory.inspectItem(input);
    if (issues.isNotEmpty) {
      setState(() => _issues = issues);
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.directory.saveItem(input);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CacheException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _issues = [BomIssue(error.message)];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final unit = _units.where((item) => item.id == _uomId).firstOrNull;
    return AlertDialog(
      title: Text(widget.item == null ? copy.addMaterial : copy.editStock),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: copy.code),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: copy.name),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _stock,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: copy.stock),
              ),
              BomReadback(text: _stock.text),
              const SizedBox(height: 12),
              Text(
                copy.category,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final category in StockCategory.values)
                    ChoiceChip(
                      label: Text(copy.categoryLabel(category)),
                      selected: _category == category,
                      onSelected: _saving
                          ? null
                          : (_) => setState(() => _category = category),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                copy.itemKind,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final kind in ItemKind.values)
                    ChoiceChip(
                      label: Text(copy.kindLabel(kind)),
                      selected: _kind == kind,
                      onSelected: (_) => setState(() {
                        _kind = kind;
                        if (widget.item == null) {
                          _code.text = widget.directory.nextItemCode(
                            _sector,
                            _kind,
                          );
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              BomChoice(
                label: copy.unit,
                value: unit == null
                    ? copy.unit
                    : '${unit.code} · ${unit.name(copy.indonesian)}',
                onTap: _saving ? null : _pickUnit,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _description,
                decoration: InputDecoration(labelText: copy.description),
              ),
              if (widget.item != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${copy.lastChanged}: ${formatChangedAt(widget.item!.updatedAt, copy.indonesian)}',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(copy.activeItem),
                value: _active,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _active = value),
              ),
              BomIssueList(
                messages: [for (final issue in _issues) copy.issue(issue)],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(copy.cancel),
        ),
        FilledButton(onPressed: _saving ? null : _save, child: Text(copy.save)),
      ],
    );
  }
}

class _UnitDialog extends StatefulWidget {
  const _UnitDialog({required this.directory, this.unit});

  final BomDirectory directory;
  final UnitOfMeasure? unit;

  @override
  State<_UnitDialog> createState() => _UnitDialogState();
}

class _UnitDialogState extends State<_UnitDialog> {
  late final _code = TextEditingController(text: widget.unit?.code ?? '');
  late final _name = TextEditingController(text: widget.unit?.nameId ?? '');
  late final _factor = TextEditingController(
    text: widget.unit?.factorToBase.format() ?? '',
  );
  late var _dimension = widget.unit?.dimension ?? MeasureDimension.count;
  List<BomIssue> _issues = const [];
  var _saving = false;

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _factor.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final input = UnitInput(
      id: widget.unit?.id,
      code: _code.text,
      nameId: name,
      nameEn: name,
      dimension: _dimension,
      factor: ScaledQuantity.tryParse(_factor.text),
    );
    final issues = widget.directory.inspectUnit(input);
    if (issues.isNotEmpty) {
      setState(() => _issues = issues);
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.directory.saveUnit(input);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CacheException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _issues = [BomIssue(error.message)];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final base = dimensionBaseCode(_dimension);
    return AlertDialog(
      title: Text(widget.unit == null ? copy.addUnit : copy.units),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: copy.code),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                decoration: InputDecoration(labelText: copy.name),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final dimension in MeasureDimension.values)
                    ChoiceChip(
                      label: Text(copy.dimensionLabel(dimension)),
                      selected: _dimension == dimension,
                      onSelected: (_) => setState(() => _dimension = dimension),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _factor,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: copy.factor,
                  helperText: copy.factorHelp(
                    _code.text.trim().isEmpty ? copy.code : _code.text.trim(),
                    base,
                  ),
                ),
              ),
              BomReadback(text: _factor.text),
              const SizedBox(height: 8),
              Text(
                copy.decimalHint,
                style: const TextStyle(
                  color: AppColors.textFaint,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              BomIssueList(
                messages: [for (final issue in _issues) copy.issue(issue)],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(copy.cancel),
        ),
        FilledButton(onPressed: _saving ? null : _save, child: Text(copy.save)),
      ],
    );
  }
}
