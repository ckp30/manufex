import 'dart:async';

import 'package:flutter/material.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/features/production/data/services/label_template_store.dart';
import 'package:manufex/features/production/domain/entities/label_template.dart';
import 'package:manufex/features/production/presentation/widgets/label_preview.dart';

/// Admin editor for the thermal label heading and which lines are printed.
class AdminLabelTemplatePanel extends StatefulWidget {
  const AdminLabelTemplatePanel({super.key});

  @override
  State<AdminLabelTemplatePanel> createState() =>
      _AdminLabelTemplatePanelState();
}

class _AdminLabelTemplatePanelState extends State<AdminLabelTemplatePanel> {
  final _store = sl<LabelTemplateStore>();
  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late bool _showWorkOrder;
  late bool _showBoxNumber;
  late bool _showQuantity;
  late bool _showDetail;
  late bool _showQr;
  late bool _showPayload;
  String? _error;

  @override
  void initState() {
    super.initState();
    final template = _store.read();
    _title = TextEditingController(text: template.title);
    _subtitle = TextEditingController(text: template.subtitle);
    _showWorkOrder = template.showWorkOrder;
    _showBoxNumber = template.showBoxNumber;
    _showQuantity = template.showQuantity;
    _showDetail = template.showDetail;
    _showQr = template.showQr;
    _showPayload = template.showPayload;
  }

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    super.dispose();
  }

  LabelTemplate get _draft {
    return LabelTemplate(
      title: _title.text.trim(),
      subtitle: _subtitle.text.trim(),
      showWorkOrder: _showWorkOrder,
      showBoxNumber: _showBoxNumber,
      showQuantity: _showQuantity,
      showDetail: _showDetail,
      showQr: _showQr,
      showPayload: _showPayload,
    );
  }

  Future<void> _save() async {
    final text = AppStrings.of(context);
    if (_title.text.trim().isEmpty) {
      setState(() => _error = text.templateTitleRequired);
      return;
    }
    await _store.save(_draft);
    unawaited(sl<SupabaseCrudSync>().sync());
    if (!mounted) return;
    setState(() => _error = null);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(text.templateSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          text.labelPreview,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        LabelPreview(template: _draft),
        const SizedBox(height: 16),
        Text(
          text.labelTemplateHint,
          style: const TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: text.labelTitle),
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _subtitle,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(labelText: text.labelSubtitle),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.surface,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Column(
            children: [
              _Toggle(
                label: text.showWorkOrder,
                value: _showWorkOrder,
                onChanged: (value) => setState(() => _showWorkOrder = value),
              ),
              _Toggle(
                label: text.showBoxNumber,
                value: _showBoxNumber,
                onChanged: (value) => setState(() => _showBoxNumber = value),
              ),
              _Toggle(
                label: text.showQuantity,
                value: _showQuantity,
                onChanged: (value) => setState(() => _showQuantity = value),
              ),
              _Toggle(
                label: text.showDetail,
                value: _showDetail,
                onChanged: (value) => setState(() => _showDetail = value),
              ),
              _Toggle(
                label: text.showQr,
                value: _showQr,
                onChanged: (value) => setState(() => _showQr = value),
              ),
              _Toggle(
                label: text.showPayload,
                value: _showPayload,
                onChanged: (value) => setState(() => _showPayload = value),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: AppColors.rose)),
        ],
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: _save,
          child: Text(text.saveTemplate),
        ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      visualDensity: VisualDensity.compact,
      title: Text(label),
      value: value,
      onChanged: onChanged,
    );
  }
}
