import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/core/error/failures.dart';
import 'package:manufex/core/utils/typedefs.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/repositories/auth_repository.dart';
import 'package:manufex/features/auth/domain/usecases/login.dart';
import 'package:manufex/features/auth/domain/usecases/logout.dart';
import 'package:manufex/features/auth/domain/usecases/restore_session.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/bom/data/models/bill_of_materials_model.dart';
import 'package:manufex/features/bom/data/models/inventory_item_model.dart';
import 'package:manufex/features/bom/data/models/unit_of_measure_model.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/presentation/bom_copy.dart';
import 'package:manufex/features/bom/presentation/pages/inventory_page.dart';

class _QuietAuth implements AuthRepository {
  @override
  ResultFuture<User> login({
    required String username,
    required String password,
  }) async {
    return const Left(CacheFailure('unused'));
  }

  @override
  Future<Either<Failure, Unit>> logout() async => const Right(unit);

  @override
  ResultFuture<User?> restoreSession() async => const Right(null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late BomDirectory directory;

  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('manufex_inventory');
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
    directory = BomDirectory(clock: () => DateTime.utc(2026, 10, 25, 9, 40));
    await directory.ensureStandardUnits();
    await directory.saveItem(
      ItemInput(
        code: 'KULIT',
        name: 'Kulit',
        kind: ItemKind.raw,
        sector: ManufacturingSector.garment,
        baseUomId: 'm',
        description: '',
        active: true,
        stock: ScaledQuantity.tryParse('12')!,
      ),
    );
    await directory.saveItem(
      ItemInput(
        code: 'SARUNG',
        name: 'Sarung tangan',
        kind: ItemKind.raw,
        category: StockCategory.supplies,
        sector: ManufacturingSector.general,
        baseUomId: 'pcs',
        description: '',
        active: true,
        stock: ScaledQuantity.tryParse('4')!,
      ),
    );
  });

  tearDownAll(() async {
    await Hive.close();
    await root.delete(recursive: true);
  });

  testWidgets('stock shows category, name, quantity, unit, and last change', (
    tester,
  ) async {
    final saved = directory.items().firstWhere((item) => item.name == 'Kulit');
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthBloc(
          login: Login(_QuietAuth()),
          logout: Logout(_QuietAuth()),
          restoreSession: RestoreSession(_QuietAuth()),
        ),
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) {
            return AppStringsHost(
              strings: AppStrings.fromBool(true),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: InventoryPage(directory: directory),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stok bahan dan barang perlengkapan'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Katalog'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);

    await tester.tap(find.text('Katalog'));
    await tester.pumpAndSettle();

    final catalog = find.byKey(const Key('inventory-catalog'));
    expect(
      find.descendant(of: catalog, matching: find.text('Kulit')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: catalog, matching: find.text('Sarung tangan')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: catalog, matching: find.text('Stok 12 M')),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Barang perlengkapan'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: catalog, matching: find.text('Sarung tangan')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: catalog, matching: find.text('Kulit')),
      findsNothing,
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: catalog, matching: find.text('Kulit')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rincian stok'), findsOneWidget);
    expect(find.text('Di tangan'), findsOneWidget);
    expect(find.text('12 M'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('inventory-history')),
        matching: find.text(formatChangedAt(saved.updatedAt, true)),
      ),
      findsWidgets,
    );
    expect(find.text('Satuan'), findsNothing);
  });

  testWidgets('stock cards stay inside a narrow screen', (tester) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthBloc(
          login: Login(_QuietAuth()),
          logout: Logout(_QuietAuth()),
          restoreSession: RestoreSession(_QuietAuth()),
        ),
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) {
            return AppStringsHost(
              strings: AppStrings.fromBool(true),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Center(
            child: SizedBox(
              width: 320,
              height: 560,
              child: InventoryPage(directory: directory),
            ),
          ),
        ),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('Katalog'));
    await _settle(tester);
    final catalog = find.byKey(const Key('inventory-catalog'));
    expect(
      find.descendant(of: catalog, matching: find.text('Sarung tangan')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: catalog, matching: find.text('Stok 4 PCS')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: catalog, matching: find.text('Sarung tangan')),
    );
    await _settle(tester);
    expect(find.text('Rincian stok'), findsOneWidget);
    expect(find.text('4 PCS'), findsOneWidget);
    expect(find.text('Barang perlengkapan'), findsWidgets);
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 8; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
    final error = tester.takeException();
    if (error != null) fail('frame $frame: $error');
  }
}
