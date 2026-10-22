import 'package:equatable/equatable.dart';
import 'package:manufex/features/production/domain/entities/work_order.dart';

/// A work order whose scanned units are still below its target.
class WorkOrderShortage extends Equatable {
  const WorkOrderShortage({
    required this.name,
    required this.workOrderNumber,
    required this.target,
    required this.completed,
    required this.shortage,
  });

  final String name;
  final String workOrderNumber;
  final int target;
  final int completed;
  final int shortage;

  @override
  List<Object?> get props => [
    name,
    workOrderNumber,
    target,
    completed,
    shortage,
  ];
}

/// Matches each work order target with the units already scanned into its boxes.
List<WorkOrderShortage> matchWorkOrderShortages(
  List<WorkOrder> orders,
  int Function(String workOrderId) scanned,
) {
  final rows = <WorkOrderShortage>[];
  for (final order in orders) {
    final counted = scanned(order.id);
    final completed = counted < 0 ? 0 : counted;
    final shortage = order.targetQuantity - completed;
    if (shortage <= 0) continue;
    final product = order.productName.trim();
    rows.add(
      WorkOrderShortage(
        name: product.isEmpty ? order.woNumber : product,
        workOrderNumber: order.woNumber,
        target: order.targetQuantity,
        completed: completed,
        shortage: shortage,
      ),
    );
  }
  rows.sort((a, b) {
    final byGap = b.shortage.compareTo(a.shortage);
    if (byGap != 0) return byGap;
    final byName = a.name.compareTo(b.name);
    if (byName != 0) return byName;
    return a.workOrderNumber.compareTo(b.workOrderNumber);
  });
  return rows;
}
