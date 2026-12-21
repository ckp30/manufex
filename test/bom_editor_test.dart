import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/models/unit_of_measure_model.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/data/services/company_field_store.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/presentation/pages/bom_editor_page.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late BomDirectory directory;

  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('manufex_bom_editor');
    Hive.init(root.path);
    registerHiveAdapters();
    await Hive.openBox<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure);
    await Hive.openBox<InventoryItemModel>(HiveBoxes.inventoryItems);
    await Hive.openBox<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials);
  });

  setUp(() async {
    await Hive.box<UnitOfMeasureModel>(HiveBoxes.unitsOfMeasure).clear();
    await Hive.box<InventoryItemModel>(HiveBoxes.inventoryItems).clear();
    await Hive.box<BillOfMaterialsModel>(HiveBoxes.billsOfMaterials).clear();
    directory = BomDirectory();
    await directory.ensureStandardUnits();
    await directory.saveItem(
      ItemInput(
        code: 'SHOE',
        name: 'Sepatu',
        kind: ItemKind.finished,
        sector: ManufacturingSector.garment,
        baseUomId: 'pcs',
        description: '',
        active: true,
        stock: ScaledQuantity.tryParse('100')!,
      ),
    );
    await directory.saveItem(
      ItemInput(
        code: 'SOL',
        name: 'Sol',
        kind: ItemKind.raw,
        sector: ManufacturingSector.garment,
        baseUomId: 'pcs',
        description: '',
        active: true,
        stock: ScaledQuantity.tryParse('100')!,
      ),
    );
  });

  tearDownAll(() async {
    await Hive.close();
    await root.delete(recursive: true);
  });

  testWidgets(
    'a recipe line shows the gross need for the production quantity',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) {
            return AppStringsHost(
              strings: AppStrings.fromBool(true),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: BomEditorPage(
            directory: directory,
            field: CompanyFieldStore(initial: ManufacturingSector.garment),
            catalogProducts: [
              CatalogProduct(
                id: 'cat-shoe',
                name: 'Sepatu',
                barcode: 'SHOE',
                isRegistered: true,
                createdAt: DateTime.utc(2026, 10, 25),
                updatedAt: DateTime.utc(2026, 10, 25),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pilih produk katalog'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sepatu · SHOE'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Susut pola'), findsOneWidget);

      final scrollable = find.byType(Scrollable).first;
      await _reveal(tester, find.text('Pilih bahan'), scrollable);
      await tester.tap(find.text('Pilih bahan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SOL · Sol').last);
      await tester.pumpAndSettle();

      await _reveal(tester, find.byKey(const Key('bom-line-qty')), scrollable);
      await tester.enterText(find.byKey(const Key('bom-line-qty')), '2');
      await _reveal(
        tester,
        find.byKey(const Key('bom-line-scrap')),
        scrollable,
      );
      await tester.enterText(find.byKey(const Key('bom-line-scrap')), '5');
      await _reveal(tester, find.byKey(const Key('bom-add-line')), scrollable);
      await tester.tap(find.byKey(const Key('bom-add-line')));
      await tester.pumpAndSettle();

      await _reveal(tester, find.byKey(const Key('bom-order-qty')), scrollable);
      await tester.enterText(find.byKey(const Key('bom-order-qty')), '10');
      await tester.pumpAndSettle();

      expect(find.text('SOL · Sol · 21 PCS'), findsOneWidget);
    },
  );
}

Future<void> _reveal(
  WidgetTester tester,
  Finder finder,
  Finder scrollable,
) async {
  await tester.scrollUntilVisible(finder, 250, scrollable: scrollable);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}
