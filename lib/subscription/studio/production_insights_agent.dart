import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/production/domain/entities/work_order_status.dart';

import 'package:flutter/material.dart';

enum InsightPrompt { summary, rejects, laggingOrders }

enum InsightTone { neutral, positive, warning, danger }

class InsightMetric {
  const InsightMetric({
    required this.label,
    required this.value,
    required this.icon,
    this.caption,
    this.tone = InsightTone.neutral,
  });

  final String label;
  final String value;
  final String? caption;
  final InsightTone tone;
  final IconData icon;
}

class InsightSection {
  const InsightSection({
    required this.title,
    required this.items,
    required this.icon,
    this.tone = InsightTone.neutral,
  });

  final String title;
  final List<String> items;
  final InsightTone tone;
  final IconData icon;
}

class InsightViewData {
  const InsightViewData({
    required this.prompt,
    required this.title,
    required this.summary,
    required this.metrics,
    required this.sections,
  });

  final InsightPrompt prompt;
  final String title;
  final String summary;
  final List<InsightMetric> metrics;
  final List<InsightSection> sections;
}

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

  InsightViewData buildView({
    required ProductionTrackingSnapshot snapshot,
    required InsightPrompt prompt,
  }) {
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

  InsightViewData _summary(ProductionTrackingSnapshot snapshot) {
    final empty =
        snapshot.activeWorkOrders == 0 &&
        snapshot.closedWorkOrders == 0 &&
        snapshot.completedBoxes == 0 &&
        snapshot.rejectUnits == 0;
    if (empty) {
      return const InsightViewData(
        prompt: InsightPrompt.summary,
        title: 'Ringkasan Produksi',
        summary:
            'Belum ada data produksi yang tersinkron dari lantai produksi.',
        metrics: [],
        sections: [
          InsightSection(
            title: 'Langkah Selanjutnya',
            icon: Icons.sync_outlined,
            tone: InsightTone.warning,
            items: [
              'Pastikan karyawan melakukan sinkronisasi work order dan box dari aplikasi mobile.',
            ],
          ),
        ],
      );
    }

    final pct = (snapshot.dailyProgress * 100).round();
    final lagging = _laggingOrders(snapshot);
    final sections = <InsightSection>[
      InsightSection(
        title: 'Pipeline Box',
        icon: Icons.inventory_2_outlined,
        items: [
          '${snapshot.openBoxes} box terbuka sedang diproses.',
          '${snapshot.inTransitBoxes} box dalam perjalanan.',
          '${snapshot.completedBoxes} box selesai, gudang menerima ${snapshot.warehouseReceivedUnits} unit.',
        ],
      ),
    ];

    if (snapshot.rejectUnits > 0) {
      sections.add(
        InsightSection(
          title: 'Kualitas & Repair',
          icon: Icons.build_circle_outlined,
          tone: InsightTone.warning,
          items: [
            '${snapshot.rejectUnits} unit reject tercatat.',
            'Repair: ${snapshot.repairWaiting} menunggu, ${snapshot.repairing} dikerjakan, ${snapshot.repairDone} selesai.',
          ],
        ),
      );
    } else {
      sections.add(
        const InsightSection(
          title: 'Kualitas & Repair',
          icon: Icons.verified_outlined,
          tone: InsightTone.positive,
          items: ['Tidak ada unit reject tercatat pada periode ini.'],
        ),
      );
    }

    if (lagging.isNotEmpty) {
      sections.add(
        InsightSection(
          title: 'Perlu Perhatian',
          icon: Icons.warning_amber_rounded,
          tone: InsightTone.warning,
          items: [
            '${lagging.length} WO masih di bawah 70% target: ${lagging.take(3).map((o) => o.woNumber).join(', ')}${lagging.length > 3 ? ', …' : ''}.',
          ],
        ),
      );
    } else if (snapshot.activeWorkOrders > 0) {
      sections.add(
        const InsightSection(
          title: 'Status WO',
          icon: Icons.check_circle_outline,
          tone: InsightTone.positive,
          items: ['WO aktif relatif seimbang terhadap target.'],
        ),
      );
    }

    return InsightViewData(
      prompt: InsightPrompt.summary,
      title: 'Ringkasan Produksi',
      summary:
          'Progres harian mencapai $pct% dari target ${snapshot.dailyTargetQuantity} unit pada ${snapshot.dailyOrderCount} WO relevan.',
      metrics: [
        InsightMetric(
          label: 'Progres Harian',
          value: '$pct%',
          caption:
              '${snapshot.dailyProducedQuantity}/${snapshot.dailyTargetQuantity} unit',
          tone: pct >= 70 ? InsightTone.positive : InsightTone.warning,
          icon: Icons.trending_up_rounded,
        ),
        InsightMetric(
          label: 'WO Aktif',
          value: '${snapshot.activeWorkOrders}',
          caption: '${snapshot.closedWorkOrders} WO selesai',
          icon: Icons.assignment_outlined,
        ),
        InsightMetric(
          label: 'Reject',
          value: '${snapshot.rejectUnits}',
          caption: snapshot.rejectUnits > 0 ? 'Perlu monitoring' : 'Terkendali',
          tone: snapshot.rejectUnits > 0
              ? InsightTone.warning
              : InsightTone.positive,
          icon: Icons.report_gmailerrorred_outlined,
        ),
      ],
      sections: sections,
    );
  }

  InsightViewData _rejects(ProductionTrackingSnapshot snapshot) {
    if (snapshot.rejectUnits == 0) {
      return const InsightViewData(
        prompt: InsightPrompt.rejects,
        title: 'Fokus Reject',
        summary: 'Tidak ada unit reject tercatat pada periode ini.',
        metrics: [
          InsightMetric(
            label: 'Total Reject',
            value: '0',
            caption: 'Terkendali',
            tone: InsightTone.positive,
            icon: Icons.verified_outlined,
          ),
        ],
        sections: [
          InsightSection(
            title: 'Rekomendasi',
            icon: Icons.lightbulb_outline,
            tone: InsightTone.positive,
            items: [
              'Pertahankan disiplin scan mutu pada setiap box.',
              'Segel box reject hanya jika diperlukan sesuai prosedur.',
            ],
          ),
        ],
      );
    }

    final produced = snapshot.dailyProducedQuantity;
    final rate = produced <= 0 ? null : (snapshot.rejectUnits / produced * 100);
    final rateText = rate == null ? '-' : '${rate.toStringAsFixed(1)}%';
    final isHigh = rate != null && rate >= 5;

    return InsightViewData(
      prompt: InsightPrompt.rejects,
      title: 'Fokus Reject',
      summary: isHigh
          ? 'Rasio reject tergolong tinggi dan perlu ditinjau segera.'
          : 'Rasio reject masih terkendali, namun tetap perlu dipantau.',
      metrics: [
        InsightMetric(
          label: 'Total Reject',
          value: '${snapshot.rejectUnits}',
          caption: 'unit',
          tone: isHigh ? InsightTone.danger : InsightTone.warning,
          icon: Icons.report_gmailerrorred_outlined,
        ),
        InsightMetric(
          label: 'Rasio Reject',
          value: rateText,
          caption: rate == null ? 'Produksi harian 0' : 'dari produksi harian',
          tone: isHigh ? InsightTone.danger : InsightTone.warning,
          icon: Icons.percent_rounded,
        ),
        InsightMetric(
          label: 'Dalam Repair',
          value: '${snapshot.repairWaiting + snapshot.repairing}',
          caption: '${snapshot.repairDone} selesai',
          tone: InsightTone.neutral,
          icon: Icons.build_outlined,
        ),
      ],
      sections: [
        InsightSection(
          title: 'Antrian Repair',
          icon: Icons.build_circle_outlined,
          tone: isHigh ? InsightTone.warning : InsightTone.neutral,
          items: [
            '${snapshot.repairWaiting} unit menunggu repair.',
            '${snapshot.repairing} unit sedang dikerjakan.',
            '${snapshot.repairDone} unit selesai diperbaiki.',
          ],
        ),
        InsightSection(
          title: 'Rekomendasi',
          icon: Icons.lightbulb_outline,
          tone: isHigh ? InsightTone.danger : InsightTone.positive,
          items: [
            isHigh
                ? 'Tinjau proses QC dan barcode pada produk dengan reject terbanyak.'
                : 'Pantau tren reject harian dan catat pola berulang jika muncul.',
          ],
        ),
      ],
    );
  }

  InsightViewData _lagging(ProductionTrackingSnapshot snapshot) {
    final lagging = _laggingOrders(snapshot);
    if (lagging.isEmpty) {
      final noActive = snapshot.activeWorkOrders == 0;
      return InsightViewData(
        prompt: InsightPrompt.laggingOrders,
        title: 'WO Tertinggal',
        summary: noActive
            ? 'Tidak ada work order aktif saat ini.'
            : 'Semua WO aktif sudah mencapai atau mendekati target.',
        metrics: [
          InsightMetric(
            label: 'WO Aktif',
            value: '${snapshot.activeWorkOrders}',
            caption: noActive ? 'Belum ada WO' : 'On track',
            tone: noActive ? InsightTone.warning : InsightTone.positive,
            icon: Icons.assignment_outlined,
          ),
        ],
        sections: [
          InsightSection(
            title: noActive ? 'Langkah Selanjutnya' : 'Rekomendasi',
            icon: noActive
                ? Icons.add_task_outlined
                : Icons.check_circle_outline,
            tone: noActive ? InsightTone.warning : InsightTone.positive,
            items: [
              noActive
                  ? 'Buat atau buka kembali work order di lantai produksi.'
                  : 'Fokus pada penyelesaian box dalam perjalanan dan penerimaan gudang.',
            ],
          ),
        ],
      );
    }

    final lowest = lagging.first;
    return InsightViewData(
      prompt: InsightPrompt.laggingOrders,
      title: 'WO Tertinggal',
      summary:
          '${lagging.length} WO aktif berada di bawah 70% target dan perlu prioritas tindak lanjut.',
      metrics: [
        InsightMetric(
          label: 'WO Tertinggal',
          value: '${lagging.length}',
          caption: 'di bawah 70%',
          tone: InsightTone.warning,
          icon: Icons.warning_amber_rounded,
        ),
        InsightMetric(
          label: 'Progres Terendah',
          value: '${(lowest.progress * 100).round()}%',
          caption: lowest.woNumber,
          tone: InsightTone.danger,
          icon: Icons.trending_down_rounded,
        ),
        InsightMetric(
          label: 'WO Aktif',
          value: '${snapshot.activeWorkOrders}',
          caption: 'total aktif',
          icon: Icons.assignment_outlined,
        ),
      ],
      sections: [
        InsightSection(
          title: 'Prioritas Tindak Lanjut',
          icon: Icons.fact_check_outlined,
          tone: InsightTone.warning,
          items: [
            for (final order in lagging.take(5))
              '${order.woNumber} — ${order.productName}: ${order.producedQuantity}/${order.targetQuantity} (${(order.progress * 100).round()}%, sisa ${order.remaining})',
            if (lagging.length > 5) '…dan ${lagging.length - 5} WO lainnya.',
          ],
        ),
        const InsightSection(
          title: 'Rekomendasi',
          icon: Icons.lightbulb_outline,
          tone: InsightTone.neutral,
          items: [
            'Prioritaskan packing dan scan pada WO dengan progres terendah agar sisa unit cepat turun.',
          ],
        ),
      ],
    );
  }

  List<WorkOrderProgress> _laggingOrders(ProductionTrackingSnapshot snapshot) {
    return [
      for (final order in snapshot.orders)
        if (order.status != WorkOrderStatus.closed && order.progress < 0.7)
          order,
    ]..sort((a, b) => a.progress.compareTo(b.progress));
  }
}
