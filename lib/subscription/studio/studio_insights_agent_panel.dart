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
  final _messages = <InsightMessage>[];

  @override
  void initState() {
    super.initState();
    _ask(InsightPrompt.summary, announce: false);
  }

  @override
  void didUpdateWidget(covariant StudioInsightsAgentPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.snapshot != widget.snapshot && _messages.isEmpty) {
      _ask(InsightPrompt.summary, announce: false);
    }
  }

  void _ask(InsightPrompt prompt, {bool announce = true}) {
    final reply = _agent.respond(
      snapshot: widget.snapshot,
      prompt: prompt,
    );
    setState(() {
      if (announce) {
        _messages.add(
          InsightMessage(
            role: InsightRole.user,
            text: _agent.labelFor(prompt),
            at: DateTime.now(),
          ),
        );
      }
      _messages.add(
        InsightMessage(
          role: InsightRole.agent,
          text: reply,
          at: DateTime.now(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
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
                Text(
                  'Asisten insight',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Ringkasan otomatis dari KPI produksi tenant (tanpa model eksternal).',
              style: TextStyle(color: AppColors.textMuted, height: 1.35),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final prompt in InsightPrompt.values)
                  OutlinedButton(
                    onPressed: () => _ask(prompt),
                    child: Text(_agent.labelFor(prompt)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            for (final message in _messages) ...[
              _Bubble(message: message),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final InsightMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.role == InsightRole.user;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? AppColors.mintDim : AppColors.backgroundLift,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          message.text,
          style: TextStyle(
            color: mine ? AppColors.mint : AppColors.text,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
