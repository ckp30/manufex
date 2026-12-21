import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/models/unit_of_measure_model.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late BomDirectory directory;
  var now = DateTime.utc(2026, 10, 25);

  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('manufex_bom_dir');
    Hive.init(root.path);
    registerHiveAdapters();
    await Hive.openBox<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure);
    await Hive.openBox<InventoryItemModel>(HiveBoxes.inventoryItems);
    await Hive.openBox<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials);
  });

  setUp(() async {
    now = DateTime.utc(2026, 10, 25);
    await Hive.box<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure).clear();
    await Hive.box<InventoryItemModel>(HiveBoxes.inventoryItems).clear();
    await Hive.box<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials).clear();
    directory = BomDirectory(clock: () => now);
    await directory.ensureStandardUnits();
  });

  tearDownAll(() async {
    await Hive.close();
    await root.delete(recursive: true);
  });

  Future<InventoryItem> addItem({
    required String name,
    required ItemKind kind,
    required String uomId,
    ManufacturingSector sector = ManufacturingSector.garment,
  }) {
    return directory.saveItem(
      ItemInput(
        code: directory.nextItemCode(sector, kind),
        name: name,
        kind: kind,
        sector: sector,
        baseUomId: uomId,
        description: '',
        active: true,
      ),
    );
  }

  BomInput input({
    String? id,
    required InventoryItem parent,
    required String version,
    required BomStatus status,
    required List<BomLine> lines,
    String? code,
  }) {
    return BomInput(
      id: id,
      code: code ?? directory.nextBomCode(parentItemId: parent.id),
      parentItemId: parent.id,
      version: version,
      baseQuantity: ScaledQuantity.tryParse('1')!,
      baseUomId: 'pcs',
      status: status,
      notes: '',
      lines: lines,
    );
  }

  test('activating a revision closes the previous active recipe', () async {
    final shoe = await addItem(
      name: 'Sepatu',
      kind: ItemKind.finished,
      uomId: 'pcs',
    );
    final sole = await addItem(name: 'Sol', kind: ItemKind.raw, uomId: 'pcs');
    final line = BomLine(
      id: '',
      itemId: sole.id,
      quantity: ScaledQuantity.tryParse('2')!,
      uomId: 'pcs',
      level: 1,
      scrapPercent: ScaledQuantity.tryParse('5')!,
      phase: 'Pasang',
      position: 0,
    );
    final first = await directory.saveBom(
      input(
        parent: shoe,
        version: '1.0',
        status: BomStatus.active,
        lines: [line],
      ),
    );
    now = now.add(const Duration(minutes: 1));
    final second = await directory.saveBom(
      input(
        parent: shoe,
        version: '1.1',
        status: BomStatus.active,
        lines: [line],
      ),
    );

    expect(directory.bom(first.id)!.status, BomStatus.deprecated);
    expect(directory.bom(second.id)!.status, BomStatus.active);
    expect(
      () => directory.saveBom(
        input(
          id: second.id,
          parent: shoe,
          version: '1.1',
          status: BomStatus.active,
          lines: [line],
          code: second.code,
        ),
      ),
      throwsA(isA<CacheException>()),
    );

    final revision = await directory.revise(second.id);
    expect(revision.status, BomStatus.draft);
    expect(revision.version, '1.2');
    expect(revision.lines.single.scrapPercent.format(), '5');
    expect(revision.id, isNot(second.id));

    final stored = Hive.box<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials)
        .get(revision.id);
    expect(stored!.toEntity().lines.single.phase, 'Pasang');

    final preview = directory.preview(
      input: input(
        id: revision.id,
        parent: shoe,
        version: revision.version,
        status: BomStatus.draft,
        lines: revision.lines,
        code: revision.code,
      ),
      orderQuantity: ScaledQuantity.tryParse('10')!,
      orderUomId: 'pcs',
    );
    expect(preview.needs.single.quantity.format(), '21');
  });

  test('a custom count unit converts into pieces', () async {
    final box = await directory.saveUnit(
      UnitInput(
        code: 'BOX',
        nameId: 'Dus',
        nameEn: 'Box',
        dimension: MeasureDimension.count,
        factor: ScaledQuantity.tryParse('12'),
      ),
    );
    final kit = await addItem(
      name: 'Set sekrup',
      kind: ItemKind.finished,
      uomId: 'pcs',
      sector: ManufacturingSector.furniture,
    );
    final screw = await addItem(
      name: 'Sekrup',
      kind: ItemKind.raw,
      uomId: 'pcs',
      sector: ManufacturingSector.furniture,
    );
    final saved = await directory.saveBom(
      BomInput(
        code: 'BOM-FG-001',
        parentItemId: kit.id,
        version: '1.0',
        baseQuantity: ScaledQuantity.tryParse('1')!,
        baseUomId: 'pcs',
        status: BomStatus.active,
        notes: '',
        lines: [
          BomLine(
            id: '',
            itemId: screw.id,
            quantity: ScaledQuantity.tryParse('1')!,
            uomId: box.id,
            level: 1,
            scrapPercent: ScaledQuantity.zero,
            phase: '',
            position: 0,
          ),
        ],
      ),
    );
    final preview = directory.preview(
      input: BomInput(
        id: saved.id,
        code: saved.code,
        parentItemId: kit.id,
        version: saved.version,
        baseQuantity: saved.baseQuantity,
        baseUomId: saved.baseUomId,
        status: saved.status,
        notes: saved.notes,
        lines: saved.lines,
      ),
      orderQuantity: ScaledQuantity.tryParse('2')!,
      orderUomId: 'pcs',
    );
    expect(preview.needs.single.quantity.format(), '24');
    expect(preview.needs.single.uomCode, 'PCS');
    expect(() => directory.deleteUnit(box.id), throwsA(isA<CacheException>()));
    expect(
      () => directory.deleteItem(screw.id),
      throwsA(isA<CacheException>()),
    );
  });

  test('footwear codes stay separate from stored sector indexes', () async {
    expect(ManufacturingSector.general.index, 7);
    expect(ManufacturingSector.footwear.index, 8);
    final shoe = await addItem(
      name: 'Sepatu',
      kind: ItemKind.finished,
      uomId: 'pcs',
      sector: ManufacturingSector.footwear,
    );
    expect(shoe.code, 'FTW-FG-001');
  });

  test('a saved formula keeps the production quantity', () async {
    final shoe = await addItem(
      name: 'Sepatu',
      kind: ItemKind.finished,
      uomId: 'pcs',
    );
    final sole = await addItem(name: 'Sol', kind: ItemKind.raw, uomId: 'pcs');
    final saved = await directory.saveBom(
      BomInput(
        code: 'BOM-FG-001',
        parentItemId: shoe.id,
        version: '1.0',
        baseQuantity: ScaledQuantity.tryParse('1')!,
        baseUomId: 'pcs',
        orderQuantity: ScaledQuantity.tryParse('10')!,
        orderUomId: 'pcs',
        status: BomStatus.draft,
        notes: '',
        lines: [
          BomLine(
            id: '',
            itemId: sole.id,
            quantity: ScaledQuantity.tryParse('2')!,
            uomId: 'pcs',
            level: 1,
            scrapPercent: ScaledQuantity.zero,
            phase: '',
            position: 0,
          ),
        ],
      ),
    );
    final stored = directory.bom(saved.id)!;
    expect(stored.orderQuantity!.format(), '10');
    expect(stored.orderUomId, 'pcs');
    expect(stored.baseQuantity.format(), '1');
  });
}
