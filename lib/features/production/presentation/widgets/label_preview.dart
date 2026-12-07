import 'package:flutter/material.dart';
import 'package:manufex/features/production/domain/entities/label_template.dart';
import 'package:manufex/features/production/domain/entities/production_session.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// On-screen review of the thermal label, including the QR when it is enabled.
class LabelPreview extends StatelessWidget {
  const LabelPreview({
    required this.template,
    this.label = LabelTemplate.sampleLabel,
    super.key,
  });

  final LabelTemplate template;
  final ProductionLabel label;

  @override
  Widget build(BuildContext context) {
    final title = template.title.trim();
    final subtitle = template.subtitle.trim();
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        width: 240,
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFFD4D4D4)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title.isNotEmpty)
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF111111),
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF111111),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1, thickness: 1, color: Color(0xFF111111)),
            ),
            if (template.showWorkOrder)
              _Field('WO', label.woNumber, strong: true),
            if (template.showBoxNumber)
              _Field('Box No', label.boxNumber, large: true),
            if (template.showQuantity)
              _Field('Qty', '${label.quantity}', large: true),
            if (template.showDetail)
              for (final line in label.detail) _Line(line),
            if (template.showQr) ...[
              const SizedBox(height: 10),
              Center(
                child: QrImageView(
                  data: label.qrData,
                  version: QrVersions.auto,
                  size: 112,
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Color(0xFF111111),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF111111),
                  ),
                ),
              ),
            ],
            if (template.showPayload) ...[
              const SizedBox(height: 12),
              Text(
                label.qrData,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF111111),
                  fontSize: 11,
                  height: 1.3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(
    this.label,
    this.value, {
    this.strong = false,
    this.large = false,
  });

  final String label;
  final String value;
  final bool strong;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: const Color(0xFF111111),
      fontSize: large ? 18 : 13,
      fontWeight: strong || large ? FontWeight.w800 : FontWeight.w500,
      height: 1.25,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              softWrap: false,
              textAlign: TextAlign.left,
              style: style,
            ),
          ),
          Text(':', style: style),
          const SizedBox(width: 8),
          Expanded(
            child: Text(value, textAlign: TextAlign.left, style: style),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFF111111),
          fontSize: 13,
          fontWeight: FontWeight.w500,
          height: 1.25,
        ),
      ),
    );
  }
}
