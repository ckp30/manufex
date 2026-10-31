import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/billing/domain/billing_service.dart';
import 'package:manufex/features/billing/domain/pricing_plan.dart';
import 'package:manufex/features/billing/domain/sales_desk.dart';
import 'package:manufex/features/billing/domain/standard_plans.dart';
import 'package:manufex/features/billing/presentation/billing_copy.dart';
import 'package:manufex/features/billing/presentation/widgets/billing_cycle_toggle.dart';
import 'package:manufex/features/billing/presentation/widgets/pricing_card.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class StudioPlanPage extends StatelessWidget {
  const StudioPlanPage({required this.portal, super.key});

  final PortalController portal;

  @override
  Widget build(BuildContext context) {
    final plan = portal.plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (plan != null) ...[
          Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.mintDim,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.workspace_premium_outlined,
                      color: AppColors.mint,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Paket aktif',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          plan.name,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${portal.employeeQuotaLabel} · ${portal.cycle.name}',
                          style: const TextStyle(color: AppColors.textFaint),
                        ),
                        if (!portal.canRegister &&
                            plan.maxEmployees != null) ...[
                          const SizedBox(height: 6),
                          const Text(
                            'Kuota karyawan penuh. Naikkan paket untuk menambah kursi.',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
        PortalPlanPicker(
          portal: portal,
          eyebrow: 'PAKET',
          title: plan == null
              ? 'Aktifkan paket untuk tim Anda.'
              : 'Ubah atau bandingkan paket.',
          subtitle: plan == null
              ? 'Pilih paket untuk membuka pendaftaran karyawan.'
              : 'Mengganti paket memperbarui kuota karyawan sesuai batas paket baru.',
        ),
      ],
    );
  }
}

/// Shared plan picker used by onboarding and Studio.
class PortalPlanPicker extends StatelessWidget {
  const PortalPlanPicker({
    required this.portal,
    this.eyebrow = 'AKUN PABRIK',
    this.title = 'Aktifkan paket untuk tim Anda.',
    this.subtitle =
        'Akun sudah dibuat. Pilih paket untuk membuka pendaftaran karyawan.',
    super.key,
  });

  final PortalController portal;
  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final copy = const BillingCopy(true);
    final billing = BillingService();
    final plans = standardPlans(indonesian: true);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 960;
        final cards = [
          for (final plan in plans)
            PricingCard(
              plan: plan,
              cycle: portal.cycle,
              copy: copy,
              billing: billing,
              onPressed: portal.busy
                  ? () {}
                  : () => plan.contactSales
                        ? _contact(context, plan)
                        : portal.choosePlan(plan),
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              eyebrow,
              style: const TextStyle(
                color: AppColors.mint,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 20),
            Center(
              child: BillingCycleToggle(
                cycle: portal.cycle,
                copy: copy,
                onChanged: portal.setCycle,
              ),
            ),
            const SizedBox(height: 20),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final card in cards)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: card,
                      ),
                    ),
                ],
              )
            else
              for (final card in cards) ...[card, const SizedBox(height: 16)],
          ],
        );
      },
    );
  }

  Future<void> _contact(BuildContext context, PricingPlan plan) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hubungi Sales'),
        content: Text(SalesDesk.email),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          TextButton(
            onPressed: () => launchUrl(SalesDesk.mailto(plan.name)),
            child: const Text('Email sales'),
          ),
        ],
      ),
    );
  }
}
