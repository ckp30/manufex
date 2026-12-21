import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';
import 'package:manufex/features/bom/presentation/bom_copy.dart';

/// Industries a company can produce in. General stays the unset default.
const productionFieldChoices = <ManufacturingSector>[
  ManufacturingSector.food,
  ManufacturingSector.beverage,
  ManufacturingSector.automotive,
  ManufacturingSector.textile,
  ManufacturingSector.garment,
  ManufacturingSector.footwear,
  ManufacturingSector.furniture,
  ManufacturingSector.electronics,
];

class ProductionFieldPicker extends StatelessWidget {
  const ProductionFieldPicker({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final ManufacturingSector value;
  final ValueChanged<ManufacturingSector> onChanged;

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.productionField,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          copy.productionFieldHelp,
          style: const TextStyle(color: AppColors.textMuted, height: 1.35),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final sector in productionFieldChoices)
              ChoiceChip(
                label: Text(copy.sectorLabel(sector)),
                selected: value == sector,
                onSelected: (_) => onChanged(sector),
              ),
          ],
        ),
      ],
    );
  }
}

BoxDecoration bomCard({Color tone = AppColors.border}) {
  return BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: tone.withValues(alpha: 0.45)),
  );
}

class BomReadback extends StatelessWidget {
  const BomReadback({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final parsed = ScaledQuantity.tryParse(text);
    if (text.trim().isEmpty) return const SizedBox.shrink();
    final label = parsed == null
        ? copy.invalidNumber
        : '${copy.readAs}: ${parsed.format(decimalComma: copy.indonesian)}';
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        label,
        style: TextStyle(
          color: parsed == null ? AppColors.rose : AppColors.textMuted,
          fontSize: 12,
        ),
      ),
    );
  }
}

Future<T?> showBomPicker<T>({
  required BuildContext context,
  required String title,
  required List<T> options,
  required String Function(T option) label,
  String? emptyLabel,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _BomPickerSheet<T>(
      title: title,
      options: options,
      label: label,
      emptyLabel: emptyLabel,
    ),
  );
}

class _BomPickerSheet<T> extends StatefulWidget {
  const _BomPickerSheet({
    required this.title,
    required this.options,
    required this.label,
    this.emptyLabel,
  });

  final String title;
  final List<T> options;
  final String Function(T option) label;
  final String? emptyLabel;

  @override
  State<_BomPickerSheet<T>> createState() => _BomPickerSheetState<T>();
}

class _BomPickerSheetState<T> extends State<_BomPickerSheet<T>> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = BomCopy.of(context);
    final needle = _query.text.trim().toLowerCase();
    final shown = widget.options
        .where((option) {
          if (needle.isEmpty) return true;
          return widget.label(option).toLowerCase().contains(needle);
        })
        .toList(growable: false);
    final height = MediaQuery.sizeOf(context).height * 0.72;
    return SafeArea(
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _query,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: copy.search,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: shown.isEmpty
                    ? Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          widget.emptyLabel ?? copy.noMatch,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      )
                    : ListView.separated(
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final option = shown[index];
                          return Material(
                            color: AppColors.surfaceHigh,
                            borderRadius: BorderRadius.circular(14),
                            child: ListTile(
                              title: Text(
                                widget.label(option),
                                style: const TextStyle(color: AppColors.text),
                              ),
                              onTap: () => Navigator.of(context).pop(option),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BomChoice extends StatelessWidget {
  const BomChoice({
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(
            Icons.expand_more,
            color: onTap == null ? AppColors.textFaint : AppColors.mint,
          ),
        ),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.text),
        ),
      ),
    );
  }
}

class BomIssueList extends StatelessWidget {
  const BomIssueList({required this.messages, super.key});

  final List<String> messages;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final message in messages)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              message,
              style: const TextStyle(color: AppColors.rose, fontSize: 13),
            ),
          ),
      ],
    );
  }
}
