import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/production/data/services/production_floor_service.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/domain/production_messages.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';

class ProductionBloc extends Bloc<ProductionEvent, ProductionState> {
  ProductionBloc({
    required ProductionFloorService floor,
    required BoxLabelPrinter printer,
  }) : _floor = floor,
       _printer = printer,
       super(const ProductionInitial()) {
    on<ProductionStarted>(_onStarted);
    on<ProductionFloorRefreshed>(_onRefreshed);
    on<ProductionWorkOrderSelected>(_onWorkOrderSelected);
    on<ProductionPackagingSelected>(_onPackagingSelected);
    on<ProductionCapacitySelected>(_onCapacitySelected);
    on<ProductionPackagingAdded>(_onPackagingAdded);
    on<ProductionPackagingDeleted>(_onPackagingDeleted);
    on<ProductionMixBoxSelected>(_onMixBoxSelected);
    on<ProductionMixBoxClosed>(_onMixBoxClosed);
    on<IncrementProduct>(_onIncrement);
    on<ProductionBarcodeScanned>(_onBarcode);
    on<ProductionPrinterConnectionChanged>(_onPrinterConnectionChanged);
    on<ProductionPrinterSyncRequested>(_onPrinterSync);
  }

  final ProductionFloorService _floor;
  final BoxLabelPrinter _printer;
  Timer? _printerSyncTimer;

  /// Drops scans already queued while the camera is paused. Slightly shorter
  /// than the scanner's 2s capture lock so the next product is accepted.
  static const _scanCooldown = Duration(milliseconds: 1700);
  DateTime? _scanLockedUntil;

  @override
  Future<void> close() {
    _printerSyncTimer?.cancel();
    return super.close();
  }

  ProductionView? get _view => state.view;

  Future<void> _onStarted(
    ProductionStarted event,
    Emitter<ProductionState> emit,
  ) async {
    emit(const ProductionLoading());
    try {
      final snapshot = await _floor.load();
      if (emit.isDone) return;
      emit(ProductionReady(ProductionView.fromSnapshot(snapshot)));
      // Do not block the floor on this. The delay lets the debug service
      // finish attaching before Android shows the Bluetooth permission UI.
      _schedulePrinterSync();
    } catch (error) {
      if (emit.isDone) return;
      emit(ProductionFailure(_message(error)));
    }
  }

  Future<void> _onRefreshed(
    ProductionFloorRefreshed event,
    Emitter<ProductionState> emit,
  ) async {
    final current = _view;
    if (current == null) {
      await _onStarted(const ProductionStarted(), emit);
      return;
    }
    await _reload(
      emit,
      current,
      () => _floor.load(workOrderId: current.workOrder?.id),
    );
  }

  Future<void> _onWorkOrderSelected(
    ProductionWorkOrderSelected event,
    Emitter<ProductionState> emit,
  ) async {
    final current = _view;
    if (current == null || event.workOrderId == current.workOrder?.id) return;
    await _reload(
      emit,
      current,
      () => _floor.load(workOrderId: event.workOrderId),
    );
  }

  Future<void> _onPackagingSelected(
    ProductionPackagingSelected event,
    Emitter<ProductionState> emit,
  ) async {
    final current = _view;
    final workOrderId = current?.workOrder?.id;
    if (current == null ||
        workOrderId == null ||
        event.packagingTypeId == current.packaging?.id) {
      return;
    }
    await _reload(
      emit,
      current,
      () => _floor.load(
        workOrderId: workOrderId,
        packagingTypeId: event.packagingTypeId,
      ),
    );
  }

  Future<void> _onBarcode(
    ProductionBarcodeScanned event,
    Emitter<ProductionState> emit,
  ) async {
    final now = DateTime.now();
    if (_scanLockedUntil != null && now.isBefore(_scanLockedUntil!)) return;
    final current = _view;
    if (current == null) return;
    final match = _matchBarcode(current, event.barcode.trim());
    if (match == null) {
      _rejectScan(emit, current, ProductionMessages.barcodeMismatch);
      return;
    }
    if (match.status == WorkOrderStatus.closed) {
      _rejectScan(emit, current, ProductionMessages.workOrderClosed);
      return;
    }
    final packaging = current.packaging;
    if (packaging == null) {
      _rejectScan(emit, current, ProductionMessages.packagingRequired);
      return;
    }
    if (match.id != current.workOrder?.id) {
      try {
        final snapshot = await _floor.load(
          workOrderId: match.id,
          packagingTypeId: packaging.id,
        );
        if (emit.isDone) return;
        emit(ProductionReady(current.withSnapshot(snapshot)));
      } catch (error) {
        if (emit.isDone) return;
        _rejectScan(emit, current, _message(error));
        return;
      }
    }
    await _onIncrement(const IncrementProduct(), emit);
  }

  /// Open orders win when the same barcode is stored more than once.
  WorkOrder? _matchBarcode(ProductionView view, String code) {
    if (code.isEmpty) return null;
    WorkOrder? closed;
    for (final order in view.workOrders) {
      if (order.barcode.trim() != code) continue;
      if (order.status != WorkOrderStatus.closed) return order;
      closed ??= order;
    }
    return closed;
  }

  void _rejectScan(
    Emitter<ProductionState> emit,
    ProductionView current,
    String message,
  ) {
    _scanLockedUntil = DateTime.now().add(_scanCooldown);
    emit(ProductionReady(current.withBanner(message)));
  }

  Future<void> _onMixBoxSelected(
    ProductionMixBoxSelected event,
    Emitter<ProductionState> emit,
  ) async {
    final current = _view;
    if (current == null) return;
    await _reload(
      emit,
      current,
      () => _floor.useMixBox(workOrderId: current.workOrder?.id),
    );
  }

  Future<void> _onMixBoxClosed(
    ProductionMixBoxClosed event,
    Emitter<ProductionState> emit,
  ) async {
    final current = _view;
    if (current == null) return;
    try {
      final mutation = await _floor.closeMixBox(
        workOrderId: current.workOrder?.id,
      );
      if (emit.isDone) return;
      final next = current.withSnapshot(mutation.snapshot);
      final label = mutation.sealedLabel;
      if (label != null) {
        emit(ProductionBoxFull(view: next, label: label));
      }
      emit(ProductionReady(next));
    } catch (error) {
      if (emit.isDone) return;
      emit(ProductionReady(current.withBanner(_message(error))));
    }
  }

  Future<void> _onCapacitySelected(
    ProductionCapacitySelected event,
    Emitter<ProductionState> emit,
  ) async {
    final current = _view;
    final packaging = current?.packaging;
    if (current == null ||
        (packaging != null &&
            packaging.maxCapacity == event.capacity &&
            !MixBox.isName(packaging.name))) {
      return;
    }
    await _reload(
      emit,
      current,
      () => _floor.useCapacity(
        maxCapacity: event.capacity,
        workOrderId: current.workOrder?.id,
      ),
    );
  }

  Future<void> _onPackagingAdded(
    ProductionPackagingAdded event,
    Emitter<ProductionState> emit,
  ) async {
    final current = _view;
    if (current == null) return;
    await _reload(
      emit,
      current,
      () => _floor.addPackaging(
        name: event.name,
        maxCapacity: event.maxCapacity,
        workOrderId: current.workOrder?.id,
      ),
    );
  }

  Future<void> _onPackagingDeleted(
    ProductionPackagingDeleted event,
    Emitter<ProductionState> emit,
  ) async {
    final current = _view;
    if (current == null) return;
    await _reload(
      emit,
      current,
      () => _floor.deletePackaging(
        packagingTypeId: event.packagingTypeId,
        workOrderId: current.workOrder?.id,
      ),
    );
  }

  Future<void> _onIncrement(
    IncrementProduct event,
    Emitter<ProductionState> emit,
  ) async {
    final now = DateTime.now();
    if (_scanLockedUntil != null && now.isBefore(_scanLockedUntil!)) return;

    final current = _view;
    if (current == null) return;
    final workOrder = current.workOrder;
    final packaging = current.packaging;
    if (workOrder == null || packaging == null) {
      emit(
        ProductionReady(
          current.withBanner('Select a work order and packaging first.'),
        ),
      );
      return;
    }
    _scanLockedUntil = DateTime.now().add(_scanCooldown);
    try {
      final mutation = await _floor.incrementProduct(
        workOrderId: workOrder.id,
        packagingTypeId: packaging.id,
      );
      if (emit.isDone) return;
      final next = current.withSnapshot(mutation.snapshot);
      final label = mutation.sealedLabel;
      if (label != null) {
        emit(ProductionBoxFull(view: next, label: label));
      }
      emit(ProductionReady(next));
    } catch (error) {
      if (emit.isDone) return;
      emit(ProductionReady(current.withBanner(_message(error))));
    }
  }

  void _schedulePrinterSync() {
    _printerSyncTimer?.cancel();
    _printerSyncTimer = Timer(const Duration(seconds: 1), () {
      if (isClosed) return;
      add(const ProductionPrinterSyncRequested());
    });
  }

  Future<void> _onPrinterSync(
    ProductionPrinterSyncRequested event,
    Emitter<ProductionState> emit,
  ) async {
    if (_view == null) return;
    final bool connected;
    try {
      connected = await _printer.ensureConnected(
        promptToEnable: event.promptToEnable,
      );
    } catch (_) {
      if (emit.isDone) return;
      final latest = _view;
      if (latest == null) return;
      emit(ProductionReady(latest.copyWith(printerConnected: false)));
      return;
    }
    if (emit.isDone) return;
    final latest = _view;
    if (latest == null) return;
    emit(
      ProductionReady(
        latest.copyWith(
          printerConnected: connected,
          printerName: _printer.connectedName ?? latest.printerName,
        ),
      ),
    );
  }

  void _onPrinterConnectionChanged(
    ProductionPrinterConnectionChanged event,
    Emitter<ProductionState> emit,
  ) {
    final current = _view;
    if (current == null) return;
    emit(
      ProductionReady(
        current.copyWith(
          printerConnected: event.connected,
          printerName: event.printerName ?? current.printerName,
        ),
      ),
    );
  }

  Future<void> _reload(
    Emitter<ProductionState> emit,
    ProductionView current,
    Future<FloorSnapshot> Function() load,
  ) async {
    try {
      final snapshot = await load();
      if (emit.isDone) return;
      emit(ProductionReady(current.withSnapshot(snapshot)));
    } catch (error) {
      if (emit.isDone) return;
      emit(ProductionReady(current.withBanner(_message(error))));
    }
  }

  String _message(Object error) {
    return switch (error) {
      CapacityException(:final message) => message,
      NotFoundException(:final message) => message,
      CacheException(:final message) => message,
      _ => 'Production line could not be updated.',
    };
  }
}
