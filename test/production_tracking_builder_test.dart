import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/catalog/data/models/reject_scan_model.dart';
import 'package:manufex/features/dashboard/domain/production_tracking_builder.dart';
import 'package:manufex/features/production/domain/entities/production_box_status.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';
import 'package:manufex/subscription/studio/production_insights_agent.dart';

void main() {
  test('builder counts WO progress, boxes, rejects, and warehouse units', () {
    final now = DateTime.utc(2026, 10, 30, 8);
    final snapshot = buildProductionTrackingSnapshot(
      now: now,
      orders: [
        TrackingOrderInput(
          id: 'wo-1',
          orderKey: 'WO-1',
          woNumber: 'WO-1',
          productName: 'Dissa Brown',
          targetQuantity: 100,
          status: WorkOrderStatus.inProgress,
          createdAt: now,
        ),
        TrackingOrderInput(
          id: 'wo-2',
          orderKey: 'WO-2',
          woNumber: 'WO-2',
          productName: 'Closed SKU',
          targetQuantity: 50,
          status: WorkOrderStatus.closed,
          createdAt: now.subtract(const Duration(days: 2)),
        ),
      ],
      boxes: [
        TrackingBoxInput(
          id: 'b1',
          orderKey: 'WO-1',
          woNumber: 'WO-1',
          productName: 'Dissa Brown',
          boxNumber: '1',
          quantity: 40,
          status: ProductionBoxStatus.inTransit,
          updatedAt: now,
        ),
        TrackingBoxInput(
          id: 'b2',
          orderKey: 'WO-1',
          woNumber: 'WO-1',
          productName: 'Dissa Brown',
          boxNumber: '2',
          quantity: 20,
          status: ProductionBoxStatus.completed,
          updatedAt: now,
        ),
      ],
      rejects: const [
        TrackingRejectInput(
          boxNumber: 'RB-1',
          qrData: 'reject-qr',
          stage: RepairStage.waiting,
        ),
        TrackingRejectInput(
          boxNumber: 'RB-1',
          qrData: 'reject-qr',
          stage: RepairStage.waiting,
        ),
        TrackingRejectInput(stage: RepairStage.waiting),
      ],
      warehouseReceivedUnits: 18,
    );

    expect(snapshot.activeWorkOrders, 1);
    expect(snapshot.closedWorkOrders, 1);
    expect(snapshot.dailyProducedQuantity, 60);
    expect(snapshot.dailyTargetQuantity, 100);
    expect(snapshot.inTransitBoxes, 1);
    expect(snapshot.completedBoxes, 1);
    expect(snapshot.rejectUnits, 3);
    expect(snapshot.repairWaiting, 1);
    expect(snapshot.warehouseReceivedUnits, 18);
    expect(snapshot.orders.first.producedQuantity, 60);
    expect(snapshot.recentBoxes, hasLength(2));
  });

  test('insights agent flags lagging orders and reject pressure', () {
    final now = DateTime.utc(2026, 10, 30);
    final snapshot = buildProductionTrackingSnapshot(
      now: now,
      orders: [
        TrackingOrderInput(
          id: 'wo-1',
          orderKey: 'WO-1',
          woNumber: 'WO-1',
          productName: 'Slow SKU',
          targetQuantity: 100,
          status: WorkOrderStatus.inProgress,
          createdAt: now,
        ),
      ],
      boxes: [
        TrackingBoxInput(
          id: 'b1',
          orderKey: 'WO-1',
          woNumber: 'WO-1',
          productName: 'Slow SKU',
          boxNumber: '1',
          quantity: 10,
          status: ProductionBoxStatus.inTransit,
          updatedAt: now,
        ),
      ],
      rejects: const [
        TrackingRejectInput(
          boxNumber: 'RB-9',
          qrData: 'qr',
          stage: RepairStage.repairing,
        ),
        TrackingRejectInput(),
        TrackingRejectInput(),
        TrackingRejectInput(),
        TrackingRejectInput(),
        TrackingRejectInput(),
      ],
      warehouseReceivedUnits: 0,
    );

    const agent = ProductionInsightsAgent();
    final summary = agent.buildView(
      snapshot: snapshot,
      prompt: InsightPrompt.summary,
    );
    final rejects = agent.buildView(
      snapshot: snapshot,
      prompt: InsightPrompt.rejects,
    );
    final lagging = agent.buildView(
      snapshot: snapshot,
      prompt: InsightPrompt.laggingOrders,
    );

    String allText(InsightViewData view) => [
      view.title,
      view.summary,
      for (final section in view.sections) ...[section.title, ...section.items],
      for (final metric in view.metrics)
        [metric.label, metric.value, ?metric.caption].join(' '),
    ].join('\n');

    expect(allText(summary), isNotEmpty);
    expect(allText(summary).toLowerCase(), contains('wo'));
    expect(allText(rejects).toLowerCase(), contains('reject'));
    expect(allText(lagging), contains('WO-1'));
    expect(agent.snapshotPayload(snapshot)['reject_units'], 6);
  });
}
