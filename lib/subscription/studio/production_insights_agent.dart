import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

enum InsightPrompt {
  summary,
  rejects,
  laggingOrders,
}

class InsightMessage {
  const InsightMessage({
    required this.role,
    required this.text,
    this.at,
  });

  final InsightRole role;
  final String text;
  final DateTime? at;
}

enum InsightRole { user, agent }

/// Deterministic production insights for Studio (no external LLM).
class ProductionInsightsAgent {
  const ProductionInsightsAgent();

  /// Payload shape reserved for a future edge LLM.
  Map<String, Object?> snapshotPayload(ProductionTrackingSnapshot snapshot) {
    return {
      'generated_at': snapshot.generatedAt.toIso8601String(),
      'active_work_orders': snapshot.activeWorkOrders,
      'closed_work_orders': snapshot.closedWorkOrders,
      'daily_order_count': snapshot.dailyOrderCount,
      'daily_target_quantity': snapshot.dailyTargetQuantity,
      'daily_produced_quantity': snapshot.dailyProducedQuantity,
      'daily_progress': snapshot.dailyProgress,
      'open_boxes': snapshot.openBoxes,
      'in_transit_boxes': snapshot.inTransitBoxes,
      'completed_boxes': snapshot.completedBoxes,
      'reject_units': snapshot.rejectUnits,
      'repair_waiting': snapshot.repairWaiting,
      'repairing': snapshot.repairing,
      'repair_done': snapshot.repairDone,
      'warehouse_received_units': snapshot.warehouseReceivedUnits,
      'orders': [
        for (final order in snapshot.orders)
          {
            'wo_number': order.woNumber,
            'product_name': order.productName,
            'target': order.targetQuantity,
            'produced': order.producedQuantity,
            'progress': order.progress,
            'status': order.status.storageValue,
          },
      ],
    };
  }

  String respond({
    required ProductionTrackingSnapshot snapshot,
    required InsightPrompt prompt,
  }) {
    // Keep payload construction so future LLM wiring stays aligned.
    snapshotPayload(snapshot);
    return switch (prompt) {
      InsightPrompt.summary => _summary(snapshot),
      InsightPrompt.rejects => _rejects(snapshot),
      InsightPrompt.laggingOrders => _lagging(snapshot),
    };
  }

  String labelFor(InsightPrompt prompt) {
    return switch (prompt) {
      InsightPrompt.summary => 'Ringkas hari ini',
      InsightPrompt.rejects => 'Fokus reject',
      InsightPrompt.laggingOrders => 'WO tertinggal',
    };
  }

  String _summary(ProductionTrackingSnapshot snapshot) {
    final empty =
        snapshot.activeWorkOrders == 0 &&
        snapshot.closedWorkOrders == 0 &&
        snapshot.completedBoxes == 0 &&
        snapshot.rejectUnits == 0;
    if (empty) {
      return 'Belum ada data produksi yang tersinkron dari lantai. '
          'Pastikan karyawan sudah sync work order dan box di aplikasi mobile.';
    }

    final pct = (snapshot.dailyProgress * 100).round();
    final lines = <String>[
      'Ringkasan produksi: $pct% dari target harian '
          '(${snapshot.dailyProducedQuantity}/${snapshot.dailyTargetQuantity} unit) '
          'pada ${snapshot.dailyOrderCount} WO relevan.',
      'Pipeline box: ${snapshot.openBoxes} terbuka, '
          '${snapshot.inTransitBoxes} dalam perjalanan, '
          '${snapshot.completedBoxes} selesai. '
          'Gudang menerima ${snapshot.warehouseReceivedUnits} unit.',
    ];
    if (snapshot.rejectUnits > 0) {
      lines.add(
        'Ada ${snapshot.rejectUnits} unit reject '
        '(antrian repair: ${snapshot.repairWaiting} menunggu, '
        '${snapshot.repairing} dikerjakan, ${snapshot.repairDone} selesai).',
      );
    } else {
      lines.add('Tidak ada unit reject yang tercatat pada periode ini.');
    }
    final lagging = _laggingOrders(snapshot);
    if (lagging.isNotEmpty) {
      lines.add(
        'Perhatian: ${lagging.length} WO masih jauh dari target '
        '(${lagging.take(3).map((o) => o.woNumber).join(', ')}'
        '${lagging.length > 3 ? ', …' : ''}).',
      );
    } else if (snapshot.activeWorkOrders > 0) {
      lines.add('WO aktif relatif seimbang terhadap target.');
    }
    return lines.join(' ');
  }

  String _rejects(ProductionTrackingSnapshot snapshot) {
    if (snapshot.rejectUnits == 0) {
      return 'Tidak ada reject unit. Pertahankan disiplin scan mutu dan '
          'segel box reject hanya jika diperlukan.';
    }
    final produced = snapshot.dailyProducedQuantity;
    final rate = produced <= 0
        ? null
        : (snapshot.rejectUnits / produced * 100);
    final rateText = rate == null
        ? 'belum bisa dihitung (produksi harian 0)'
        : '${rate.toStringAsFixed(1)}% terhadap produksi harian';
    return 'Reject: ${snapshot.rejectUnits} unit ($rateText). '
        'Antrian repair — menunggu ${snapshot.repairWaiting}, '
        'dikerjakan ${snapshot.repairing}, selesai ${snapshot.repairDone}. '
        '${rate != null && rate >= 5 ? 'Rasio reject tinggi; tinjau barcode/QC pada produk dengan reject terbanyak.' : 'Rasio masih terkendali; pantau tren harian.'}';
  }

  String _lagging(ProductionTrackingSnapshot snapshot) {
    final lagging = _laggingOrders(snapshot);
    if (lagging.isEmpty) {
      if (snapshot.activeWorkOrders == 0) {
        return 'Tidak ada WO aktif. Buat atau buka kembali work order di lantai produksi.';
      }
      return 'Semua WO aktif sudah mendekati atau melampaui 70% target. '
          'Fokus ke penyelesaian box in-transit dan penerimaan gudang.';
    }
    final detail = lagging
        .take(5)
        .map(
          (order) =>
              '${order.woNumber} (${order.productName}): '
              '${order.producedQuantity}/${order.targetQuantity} '
              '(${(order.progress * 100).round()}%, sisa ${order.remaining})',
        )
        .join('; ');
    return 'WO tertinggal (<70% target, belum closed): $detail. '
        'Prioritaskan packing dan scan agar sisa unit turun.';
  }

  List<WorkOrderProgress> _laggingOrders(ProductionTrackingSnapshot snapshot) {
    return [
      for (final order in snapshot.orders)
        if (order.status != WorkOrderStatus.closed && order.progress < 0.7)
          order,
    ]..sort((a, b) => a.progress.compareTo(b.progress));
  }
}
