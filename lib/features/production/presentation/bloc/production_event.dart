import 'package:equatable/equatable.dart';

sealed class ProductionEvent extends Equatable {
  const ProductionEvent();

  @override
  List<Object?> get props => const [];
}

final class ProductionStarted extends ProductionEvent {
  const ProductionStarted();
}

/// Reloads work orders and packaging without clearing the current selection.
final class ProductionFloorRefreshed extends ProductionEvent {
  const ProductionFloorRefreshed();
}

final class ProductionWorkOrderSelected extends ProductionEvent {
  const ProductionWorkOrderSelected(this.workOrderId);

  final String workOrderId;

  @override
  List<Object?> get props => [workOrderId];
}

final class ProductionPackagingSelected extends ProductionEvent {
  const ProductionPackagingSelected(this.packagingTypeId);

  final String packagingTypeId;

  @override
  List<Object?> get props => [packagingTypeId];
}

/// Chooses how many pieces fit in one pack. Creates the pack size when missing.
final class ProductionCapacitySelected extends ProductionEvent {
  const ProductionCapacitySelected(this.capacity);

  final int capacity;

  @override
  List<Object?> get props => [capacity];
}

/// Opens the shared mix box for leftovers under 12.
final class ProductionMixBoxSelected extends ProductionEvent {
  const ProductionMixBoxSelected();
}

/// Seals the open mix box before it reaches 12.
final class ProductionMixBoxClosed extends ProductionEvent {
  const ProductionMixBoxClosed();
}

final class ProductionPackagingAdded extends ProductionEvent {
  const ProductionPackagingAdded({
    required this.name,
    required this.maxCapacity,
  });

  final String name;
  final int maxCapacity;

  @override
  List<Object?> get props => [name, maxCapacity];
}

final class ProductionPackagingDeleted extends ProductionEvent {
  const ProductionPackagingDeleted(this.packagingTypeId);

  final String packagingTypeId;

  @override
  List<Object?> get props => [packagingTypeId];
}

/// Adds one scanned or counted unit to the open box.
final class IncrementProduct extends ProductionEvent {
  const IncrementProduct();
}

/// Counts one unit on the work order that owns [barcode].
final class ProductionBarcodeScanned extends ProductionEvent {
  const ProductionBarcodeScanned(this.barcode);

  final String barcode;

  @override
  List<Object?> get props => [barcode];
}

/// Kept so existing scan and button calls keep incrementing the same box.
final class ProductionUnitAdded extends IncrementProduct {
  const ProductionUnitAdded();
}

/// Applies a connect or disconnect the operator chose in the printer list.
final class ProductionPrinterConnectionChanged extends ProductionEvent {
  const ProductionPrinterConnectionChanged({
    required this.connected,
    this.printerName,
  });

  final bool connected;
  final String? printerName;

  @override
  List<Object?> get props => [connected, printerName];
}

final class ProductionPrinterSyncRequested extends ProductionEvent {
  const ProductionPrinterSyncRequested({this.promptToEnable = false});

  /// Opens the system Bluetooth screen when the adapter is off.
  /// Automatic sync leaves this false so launch does not stop the activity.
  final bool promptToEnable;

  @override
  List<Object?> get props => [promptToEnable];
}
