import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/production/domain/mix_box.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/bloc/production_event.dart';
import 'package:manufex/features/production/presentation/bloc/production_state.dart';

/// Pack size picker. The operator chooses 12, 18, 20, or a custom pcs count.
class PackagingCapacityDropdown extends StatefulWidget {
  const PackagingCapacityDropdown({required this.view, super.key});

  final ProductionView view;

  static const presetCapacities = [12, 18, 20];

  @override
  State<PackagingCapacityDropdown> createState() =>
      _PackagingCapacityDropdownState();
}

class _PackagingCapacityDropdownState extends State<PackagingCapacityDropdown> {
  final _fieldKey = GlobalKey();
  final _layerLink = LayerLink();
  final _overlay = OverlayPortalController();

  void _toggle() {
    if (_overlay.isShowing) {
      _overlay.hide();
    } else {
      _overlay.show();
    }
    setState(() {});
  }

  void _close() {
    if (_overlay.isShowing) _overlay.hide();
    if (mounted) setState(() {});
  }

  Future<void> _choose(int capacity) async {
    _close();
    context.read<ProductionBloc>().add(ProductionCapacitySelected(capacity));
  }

  void _chooseMix() {
    _close();
    context.read<ProductionBloc>().add(const ProductionMixBoxSelected());
  }

  Future<void> _chooseCustom() async {
    _close();
    final capacity = await showDialog<int>(
      context: context,
      builder: (context) => const _CustomCapacityDialog(),
    );
    if (!mounted || capacity == null) return;
    context.read<ProductionBloc>().add(ProductionCapacitySelected(capacity));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    final packaging = widget.view.packaging;
    final mixSelected = packaging != null && MixBox.isName(packaging.name);
    final capacity = packaging?.maxCapacity;
    final open = _overlay.isShowing;
    final label = mixSelected
        ? text.mixBox
        : capacity == null
        ? text.choosePcsPerPack
        : '$capacity pcs';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverlayPortal(
          controller: _overlay,
          overlayChildBuilder: (context) =>
              _menu(capacity, mixSelected: mixSelected),
          child: CompositedTransformTarget(
            link: _layerLink,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: _fieldKey,
                borderRadius: BorderRadius.circular(16),
                onTap: _toggle,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: text.pcsPerPack,
                    prefixIcon: const Icon(Icons.inventory_2_outlined),
                    suffixIcon: Icon(
                      open ? Icons.expand_less : Icons.expand_more,
                      color: AppColors.mint,
                    ),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: capacity == null && !mixSelected
                          ? AppColors.textFaint
                          : AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (mixSelected) ...[
          const SizedBox(height: 6),
          Text(
            text.mixBoxHint,
            style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _menu(int? selected, {required bool mixSelected}) {
    final text = AppStrings.of(context);
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final width = box?.hasSize ?? false ? box!.size.width : 280.0;
    final presets = PackagingCapacityDropdown.presetCapacities;
    final customSelected =
        !mixSelected && selected != null && !presets.contains(selected);
    final rowCount = presets.length + 2;
    final listHeight = math.min(64.0 * rowCount, 360.0);

    return SizedBox.expand(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _close,
              behavior: HitTestBehavior.opaque,
              child: const ColoredBox(color: Color(0x00000000)),
            ),
          ),
          CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.bottomLeft,
            followerAnchor: Alignment.topLeft,
            offset: const Offset(0, 6),
            child: SizedBox(
              width: width,
              child: Material(
                color: AppColors.surfaceHigh,
                elevation: 8,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  height: listHeight,
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final capacity in presets)
                        ListTile(
                          dense: true,
                          selected: !mixSelected && selected == capacity,
                          selectedColor: AppColors.mint,
                          selectedTileColor: AppColors.mintDim,
                          title: Text('$capacity pcs'),
                          onTap: () => _choose(capacity),
                        ),
                      ListTile(
                        dense: true,
                        selected: mixSelected,
                        selectedColor: AppColors.mint,
                        selectedTileColor: AppColors.mintDim,
                        title: Text(text.mixBox),
                        onTap: _chooseMix,
                      ),
                      ListTile(
                        dense: true,
                        selected: customSelected,
                        selectedColor: AppColors.mint,
                        selectedTileColor: AppColors.mintDim,
                        title: Text(text.custom),
                        subtitle: Text(
                          customSelected
                              ? '$selected pcs'
                              : text.enterPcsPerPack,
                        ),
                        onTap: _chooseCustom,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomCapacityDialog extends StatefulWidget {
  const _CustomCapacityDialog();

  @override
  State<_CustomCapacityDialog> createState() => _CustomCapacityDialogState();
}

class _CustomCapacityDialogState extends State<_CustomCapacityDialog> {
  final _capacity = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _capacity.dispose();
    super.dispose();
  }

  void _save() {
    final value = int.tryParse(_capacity.text.trim()) ?? 0;
    if (value <= 0) {
      setState(
        () =>
            _error = AppStrings.of(context)
                .phrase('Capacity must be at least 1.'),
      );
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(text.customCapacity),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _capacity,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(labelText: text.pcsPerPack),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              text.phrase(_error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(text.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 48),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: _save,
          child: Text(text.use),
        ),
      ],
    );
  }
}
