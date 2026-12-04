import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/subscription/studio/production_insights_agent.dart';

class StudioInsightsAgentPanel extends StatefulWidget {
  const StudioInsightsAgentPanel({required this.snapshot, super.key});

  final ProductionTrackingSnapshot snapshot;

  @override
  State<StudioInsightsAgentPanel> createState() =>
      _StudioInsightsAgentPanelState();
}

class _StudioInsightsAgentPanelState extends State<StudioInsightsAgentPanel> {
  static const _agent = ProductionInsightsAgent();
  InsightPrompt _selected = InsightPrompt.summary;

  @override
  Widget build(BuildContext context) {
    final view = _agent.buildView(
      snapshot: widget.snapshot,
      prompt: _selected,
    );

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome, color: AppColors.mint, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Asisten Insight',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Ringkasan visual dari KPI produksi tenant untuk membantu keputusan cepat.',
              style: TextStyle(color: AppColors.textMuted, height: 1.35),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final prompt in InsightPrompt.values)
                  ChoiceChip(
                    label: Text(_agent.labelFor(prompt)),
                    selected: _selected == prompt,
                    onSelected: (_) => setState(() => _selected = prompt),
                    selectedColor: AppColors.mintDim,
                    backgroundColor: AppColors.backgroundLift,
                    side: BorderSide(
                      color: _selected == prompt
                          ? AppColors.mint.withValues(alpha: 0.35)
                          : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      color: _selected == prompt
                          ? AppColors.mint
                          : AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                    showCheckmark: false,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _InsightVisual(view: view),
          ],
        ),
      ),
    );
  }
}

class _InsightVisual extends StatelessWidget {
  const _InsightVisual({required this.view});

  final InsightViewData view;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: Column(
        key: ValueKey(view.prompt),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SummaryBanner(view: view),
          if (view.metrics.isNotEmpty) ...[
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 680;
                final itemWidth = wide
                    ? (constraints.maxWidth - 12 * (view.metrics.length - 1)) /
                        view.metrics.length
                    : (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final metric in view.metrics)
                      SizedBox(
                        width: view.metrics.length == 1
                            ? constraints.maxWidth
                            : itemWidth.clamp(140, constraints.maxWidth),
                        child: _MetricCard(metric: metric),
                      ),
                  ],
                );
              },
            ),
          ],
          if (view.sections.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (var i = 0; i < view.sections.length; i++) ...[
              _SectionCard(section: view.sections[i]),
              if (i != view.sections.length - 1) const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}

class _SummaryBanner extends StatelessWidget {
  const _SummaryBanner({required this.view});

  final InsightViewData view;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.mintDim.withValues(alpha: 0.55),
            AppColors.backgroundLift,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mint.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.mint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.insights_rounded, color: AppColors.mint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  view.title,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  view.summary,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric});

  final InsightMetric metric;

  @override
  Widget build(BuildContext context) {
    final color = _toneColor(metric.tone);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundLift,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(metric.icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  metric.label,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            metric.value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          if (metric.caption != null) ...[
            const SizedBox(height: 6),
            Text(
              metric.caption!,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section});

  final InsightSection section;

  @override
  Widget build(BuildContext context) {
    final color = _toneColor(section.tone);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundLift,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(section.icon, size: 16, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  section.title,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < section.items.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(top: 7, right: 10),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Text(
                    section.items[i],
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
            if (i != section.items.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

Color _toneColor(InsightTone tone) {
  return switch (tone) {
    InsightTone.neutral => AppColors.mint,
    InsightTone.positive => AppColors.mint,
    InsightTone.warning => AppColors.amber,
    InsightTone.danger => AppColors.rose,
  };
}
