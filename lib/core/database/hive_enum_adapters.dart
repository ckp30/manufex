import 'package:hive/hive.dart';
import 'package:manufex/core/database/hive_boxes.dart';
import 'package:manufex/core/sync/sync_status.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

class SyncStatusAdapter extends TypeAdapter<SyncStatus> {
  @override
  final int typeId = HiveTypeIds.syncStatus;

  @override
  SyncStatus read(BinaryReader reader) {
    return SyncStatus.values[reader.readByte()];
  }

  @override
  void write(BinaryWriter writer, SyncStatus obj) {
    writer.writeByte(obj.index);
  }
}

class WorkOrderStatusAdapter extends TypeAdapter<WorkOrderStatus> {
  @override
  final int typeId = HiveTypeIds.workOrderStatus;

  @override
  WorkOrderStatus read(BinaryReader reader) {
    return WorkOrderStatus.values[reader.readByte()];
  }

  @override
  void write(BinaryWriter writer, WorkOrderStatus obj) {
    writer.writeByte(obj.index);
  }
}

class ProductionBoxStatusAdapter extends TypeAdapter<ProductionBoxStatus> {
  @override
  final int typeId = HiveTypeIds.productionBoxStatus;

  @override
  ProductionBoxStatus read(BinaryReader reader) {
    return ProductionBoxStatus.values[reader.readByte()];
  }

  @override
  void write(BinaryWriter writer, ProductionBoxStatus obj) {
    writer.writeByte(obj.index);
  }
}
