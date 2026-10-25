import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/database/hive_registrar.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/catalog/data/services/product_report_excel.dart';
import 'package:manufex/features/catalog/data/services/product_report_service.dart';
import 'package:manufex/features/catalog/domain/entities/product_report.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/models/production_box_model.dart';
import 'package:manufex/features/production/data/models/work_order_model.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/models/warehouse_inbound_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late ProductReportService reports;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('manufex_product_report');
    Hive.init(directory.path);
    registerHiveAdapters();
    await Hive.openBox<WorkOrderModel>(HiveBoxes.workOrders);
    await Hive.openBox<ProductionBoxModel>(HiveBoxes.productionBoxes);
    await Hive.openBox<WarehouseInboundModel>(HiveBoxes.warehouseInbounds);
    await Hive.openBox<RejectScanModel>(HiveBoxes.rejectScans);
  });

  setUp(() async {
    await Hive.box<WorkOrderModel>(HiveBoxes.workOrders).clear();
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).clear();
    await Hive.box<WarehouseInboundModel>(HiveBoxes.warehouseInbounds).clear();
    await Hive.box<RejectScanModel>(HiveBoxes.rejectScans).clear();
    reports = ProductReportService(
      workOrders: WorkOrderLocalService(),
      boxes: ProductionBoxLocalService(),
      inbounds: WarehouseInboundLocalService(),
      scans: RejectScanLocalService(),
    );
  });

  tearDownAll(() async {
    await Hive.close();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  });

  test('groups scanned products and splits selesai from reject', () async {
    final day = DateTime(2026, 10, 14, 9);
    await Hive.box<WorkOrderModel>(HiveBoxes.workOrders).put(
      'wo-1',
      WorkOrderModel(
        id: 'wo-1',
        woNumber: 'WO-1',
        productName: 'Dus Karton',
        barcode: '123',
        targetQuantity: 20,
        status: WorkOrderStatus.inProgress,
        createdAt: day,
        updatedAt: day,
      ),
    );
    await Hive.box<ProductionBoxModel>(HiveBoxes.productionBoxes).putAll({
      'empty': _box(
        id: 'empty',
        counter: 0,
        status: ProductionBoxStatus.inProduction,
        at: day,
      ),
      'done': _box(
        id: 'done',
        counter: 10,
        status: ProductionBoxStatus.completed,
        at: day,
      ),
      'short': _box(
        id: 'short',
        counter: 8,
        status: ProductionBoxStatus.completed,
        at: day,
      ),
    });
    await Hive.box<WarehouseInboundModel>(HiveBoxes.warehouseInbounds).put(
      'in-1',
      WarehouseInboundModel(
        id: 'in-1',
        productionBoxId: 'short',
        expectedQuantity: 8,
        receivedQuantity: 8,
        rejectQuantity: 3,
        rejectReason: 'Rusak',
        createdAt: day,
        updatedAt: day,
      ),
    );

    final report = reports.build();

    expect(report.lines, hasLength(1));
    final line = report.lines.single;
    expect(line.productName, 'Dus Karton');
    expect(line.date, DateTime(2026, 10, 14));
    expect(line.quantity, 18);
    expect(line.completed, 18);
    expect(line.rejected, 3);
    expect(line.boxNumbers, ['done', 'short']);
    final contents = reports.boxContents();
    expect(contents.map((entry) => entry.boxNumber), ['done', 'short']);
    expect(
      contents.every((entry) => entry.productName == 'Dus Karton'),
      isTrue,
    );
    expect(contents.map((entry) => entry.quantity), [10, 8]);
    expect(report.completed, 18);
    expect(report.rejected, 3);
    expect(report.overall, 21);
  });

  test('excel report lists rows and grand totals', () async {
    final emptyXml = _sheetXml(buildProductReportXlsx(reports.build()));
    expect(emptyXml, contains('Belum ada produk yang discan.'));

    final bytes = buildProductReportXlsx(
      ProductReport([
        ProductReportLine(
          date: DateTime(2026, 10, 14),
          productName: 'Dus Karton',
          quantity: 18,
          completed: 18,
          rejected: 3,
        ),
      ]),
    );
    final archive = ZipDecoder().decodeBytes(bytes);
    final xml = _sheetXml(bytes);

    expect(xml, contains('Laporan Riwayat Produk'));
    expect(xml, contains('Ringkasan'));
    expect(xml, contains('Tanggal'));
    expect(xml, contains('Nama barang'));
    expect(xml, contains('Total selesai'));
    expect(xml, contains('Total reject'));
    expect(xml, contains('Total keseluruhan'));
    expect(xml, contains('Dus Karton'));
    expect(xml, contains('14/10/2026'));
    expect(xml, contains('<v>18</v>'));
    expect(xml, contains('<v>3</v>'));
    expect(xml, contains('<v>21</v>'));
    expect(archive.files.any((file) => file.name == 'xl/styles.xml'), isTrue);
    expect(bytes.first, 0x50);
    expect(bytes[1], 0x4b);
  });
}

String _sheetXml(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final sheet = archive.files.firstWhere(
    (file) => file.name == 'xl/worksheets/sheet1.xml',
  );
  return utf8.decode(sheet.content);
}

ProductionBoxModel _box({
  required String id,
  required int counter,
  required ProductionBoxStatus status,
  required DateTime at,
}) {
  return ProductionBoxModel(
    id: id,
    boxNumber: id,
    uniqueCode: id,
    qrData: id,
    workOrderId: 'wo-1',
    packagingTypeId: 'pkg-1',
    maxCapacity: 20,
    contentCounter: counter,
    currentStatus: status,
    createdAt: at,
    updatedAt: at,
    completedAt: status == ProductionBoxStatus.completed ? at : null,
  );
}
