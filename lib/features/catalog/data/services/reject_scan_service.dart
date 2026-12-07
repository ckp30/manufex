import 'dart:async';

import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/domain/production_codes.dart';
import 'package:uuid/uuid.dart';

/// Packs rejected units into a mixed reject box and issues a reject QR for
/// repair stock.
class RejectScanService {
  RejectScanService({
    required WorkOrderLocalService workOrders,
    required RejectScanLocalService scans,
    Future<void> Function()? onChanged,
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _workOrders = workOrders,
       _scans = scans,
       _onChanged = onChanged,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final WorkOrderLocalService _workOrders;
  final RejectScanLocalService _scans;
  final Future<void> Function()? _onChanged;
  final Uuid _uuid;
  final DateTime Function() _clock;

  /// Scans one rejected product into the shared open mixed reject box.
  Future<RejectScanModel> record(String barcode) async {
    final code = barcode.trim();
    if (code.isEmpty) {
      throw const CacheException('Barcode tidak sesuai work order');
    }
    final order = _workOrders.findByBarcode(code);
    if (order == null) {
      throw const CacheException('Barcode tidak sesuai work order');
    }
    final now = _clock();
    final boxNumber = _openMixBox() ?? _nextBoxNumber();
    final scan = RejectScanModel(
      id: _uuid.v4(),
      barcode: code,
      workOrderId: order.id,
      productName: order.productName,
      boxNumber: boxNumber,
      stage: RepairStage.waiting,
      createdAt: now,
      updatedAt: now,
    );
    await _scans.put(scan);
    final notify = _onChanged;
    if (notify != null) unawaited(notify());
    return scan;
  }

  /// Seals the open mixed reject box and creates its reject QR payload.
  Future<RejectRepairBox> sealBox(String boxNumber) async {
    final rows =
        [
          for (final scan in _scans.getAll())
            if (scan.boxNumber == boxNumber && !scan.isSealed) scan,
        ]..sort((a, b) {
          final byTime = a.createdAt.compareTo(b.createdAt);
          if (byTime != 0) return byTime;
          final byOrder = a.workOrderId.compareTo(b.workOrderId);
          if (byOrder != 0) return byOrder;
          return a.id.compareTo(b.id);
        });
    if (rows.isEmpty) {
      throw const CacheException('Box reject masih kosong.');
    }
    final now = _clock();
    final first = rows.first;
    final payload = ProductionCodes.rejectQrPayload(
      workOrderId: first.workOrderId,
      boxNumber: boxNumber,
      at: now,
    );
    for (final scan in rows) {
      await _scans.put(
        scan.copyWith(
          qrData: payload,
          stage: RepairStage.waiting,
          updatedAt: now,
          syncStatus: SyncStatus.pending,
          clearLastSyncedAt: true,
        ),
      );
    }
    final notify = _onChanged;
    if (notify != null) unawaited(notify());
    return _scans.findRepairBox(boxNumber) ??
        RejectRepairBox(
          boxNumber: boxNumber,
          workOrderId: first.workOrderId,
          productName: MixBox.name,
          quantity: rows.length,
          stage: RepairStage.waiting,
          updatedAt: now,
          qrData: payload,
        );
  }

  /// Builds the thermal printer label for a sealed mixed reject box.
  ProductionLabel labelFor(RejectRepairBox box) {
    return ProductionLabel(
      boxId: box.boxNumber,
      qrData: box.qrData ?? box.boxNumber,
      woNumber: MixBox.name,
      boxNumber: box.boxNumber,
      quantity: box.quantity,
      detail: box.lines,
    );
  }

  /// Updates the repair stage of every unit inside a sealed reject box.
  Future<RejectRepairBox> setBoxStage({
    required String rawCode,
    required RepairStage stage,
  }) async {
    final box = _scans.findRepairBox(rawCode);
    if (box == null) {
      throw const NotFoundException('QR reject tidak ditemukan.');
    }
    final now = _clock();
    for (final scan in _scans.getAll()) {
      if (scan.boxNumber != box.boxNumber || !scan.isSealed) continue;
      await _scans.put(
        scan.copyWith(
          stage: stage,
          updatedAt: now,
          syncStatus: SyncStatus.pending,
          clearLastSyncedAt: true,
        ),
      );
    }
    final notify = _onChanged;
    if (notify != null) unawaited(notify());
    return _scans.findRepairBox(box.boxNumber) ??
        RejectRepairBox(
          boxNumber: box.boxNumber,
          workOrderId: box.workOrderId,
          productName: box.productName,
          quantity: box.quantity,
          stage: stage,
          updatedAt: now,
          lines: box.lines,
          qrData: box.qrData,
        );
  }

  String? _openMixBox() {
    for (final scan in _scans.getAll()) {
      final number = scan.boxNumber;
      if (number != null && !scan.isSealed) return number;
    }
    return null;
  }

  String _nextBoxNumber() {
    var highest = 0;
    final pattern = RegExp(r'^RB-(\d+)$');
    for (final scan in _scans.getAll()) {
      final code = scan.boxNumber;
      if (code == null) continue;
      final match = pattern.firstMatch(code);
      final value = match == null ? null : int.tryParse(match.group(1)!);
      if (value != null && value > highest) highest = value;
    }
    return ProductionCodes.rejectBoxNumber(highest + 1);
  }
}
