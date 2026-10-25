import 'package:equatable/equatable.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';

/// How a sealed box label is arranged on the thermal printer.
class LabelTemplate extends Equatable {
  const LabelTemplate({
    required this.title,
    required this.subtitle,
    required this.showWorkOrder,
    required this.showBoxNumber,
    required this.showQuantity,
    required this.showDetail,
    required this.showQr,
    required this.showPayload,
    this.updatedAt,
  });

  static const standard = LabelTemplate(
    title: 'MANUFEX',
    subtitle: 'PRODUCTION BOX',
    showWorkOrder: true,
    showBoxNumber: true,
    showQuantity: true,
    showDetail: true,
    showQr: true,
    showPayload: true,
  );

  /// Printed by the operator to check the current template.
  static const sampleLabel = ProductionLabel(
    boxId: 'label-test',
    qrData: 'TEST-LABEL',
    woNumber: 'TEST',
    boxNumber: 'B-000',
    quantity: 1,
    detail: ['TEST · Sample · 1'],
  );

  final String title;
  final String subtitle;
  final bool showWorkOrder;
  final bool showBoxNumber;
  final bool showQuantity;
  final bool showDetail;
  final bool showQr;
  final bool showPayload;
  final DateTime? updatedAt;

  LabelTemplate copyWith({
    String? title,
    String? subtitle,
    bool? showWorkOrder,
    bool? showBoxNumber,
    bool? showQuantity,
    bool? showDetail,
    bool? showQr,
    bool? showPayload,
    DateTime? updatedAt,
  }) {
    return LabelTemplate(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      showWorkOrder: showWorkOrder ?? this.showWorkOrder,
      showBoxNumber: showBoxNumber ?? this.showBoxNumber,
      showQuantity: showQuantity ?? this.showQuantity,
      showDetail: showDetail ?? this.showDetail,
      showQr: showQr ?? this.showQr,
      showPayload: showPayload ?? this.showPayload,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'subtitle': subtitle,
      'show_work_order': showWorkOrder,
      'show_box_number': showBoxNumber,
      'show_quantity': showQuantity,
      'show_detail': showDetail,
      'show_qr': showQr,
      'show_payload': showPayload,
      'updated_at': updatedAt?.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toRemote() {
    return {
      'id': 'default',
      ...toJson(),
      'updated_at': (updatedAt ?? DateTime.now().toUtc()).toIso8601String(),
    };
  }

  factory LabelTemplate.fromJson(Map<String, dynamic> json) {
    final title = (json['title'] as String?)?.trim() ?? '';
    return LabelTemplate(
      title: title.isEmpty ? standard.title : title,
      subtitle: (json['subtitle'] as String?) ?? standard.subtitle,
      showWorkOrder: json['show_work_order'] != false,
      showBoxNumber: json['show_box_number'] != false,
      showQuantity: json['show_quantity'] != false,
      showDetail: json['show_detail'] != false,
      showQr: json['show_qr'] != false,
      showPayload: json['show_payload'] != false,
      updatedAt: _time(json['updated_at']),
    );
  }

  static DateTime? _time(Object? value) {
    if (value is DateTime) return value.toUtc();
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }

  @override
  List<Object?> get props => [
    title,
    subtitle,
    showWorkOrder,
    showBoxNumber,
    showQuantity,
    showDetail,
    showQr,
    showPayload,
    updatedAt,
  ];
}
