import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/billing_quote.dart';
import 'package:manufex/features/billing/domain/billing_service.dart';
import 'package:manufex/features/billing/domain/pricing_plan.dart';
import 'package:manufex/features/billing/domain/sales_desk.dart';
import 'package:manufex/features/billing/domain/standard_plans.dart';
import 'package:manufex/features/billing/presentation/billing_copy.dart';
import 'package:manufex/features/billing/presentation/widgets/billing_cycle_toggle.dart';
import 'package:manufex/features/billing/presentation/widgets/pricing_card.dart';
import 'package:url_launcher/url_launcher.dart';

class PricingPage extends StatefulWidget {
  const PricingPage({super.key, this.billing});

  final BillingService? billing;

  @override
  State<PricingPage> createState() => _PricingPageState();
}

class _PricingPageState extends State<PricingPage> {
  var _cycle = BillingCycle.monthly;
  late final BillingService _billing = widget.billing ?? BillingService();

  @override
  Widget build(BuildContext context) {
    final copy = BillingCopy(AppStrings.of(context).indonesian);
    final plans = standardPlans(indonesian: copy.indonesian);
    return Scaffold(
      appBar: AppBar(title: Text(copy.title)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 960;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Text(
                  copy.subtitle,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 24),
                Center(
                  child: BillingCycleToggle(
                    cycle: _cycle,
                    copy: copy,
                    onChanged: (cycle) => setState(() => _cycle = cycle),
                  ),
                ),
                const SizedBox(height: 24),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final plan in plans)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: _card(plan, copy),
                          ),
                        ),
                    ],
                  )
                else
                  for (final plan in plans) ...[
                    _card(plan, copy),
                    const SizedBox(height: 16),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _card(PricingPlan plan, BillingCopy copy) {
    return PricingCard(
      plan: plan,
      cycle: _cycle,
      copy: copy,
      billing: _billing,
      onPressed: () => plan.contactSales
          ? _contactSales(plan, copy)
          : _showQuote(plan, copy),
    );
  }

  Future<void> _showQuote(PricingPlan plan, BillingCopy copy) async {
    final quote = _billing.createQuote(
      accountId: _accountId(),
      plan: plan,
      cycle: _cycle,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _QuoteDialog(quote: quote, copy: copy),
    );
  }

  Future<void> _contactSales(PricingPlan plan, BillingCopy copy) async {
    final whatsApp = SalesDesk.whatsApp(plan.name);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(copy.contactSales),
          content: Text(plan.description),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(copy.close),
            ),
            if (whatsApp != null)
              TextButton(
                onPressed: () => _open(whatsApp, copy),
                child: Text(copy.whatsAppSales),
              ),
            TextButton(
              onPressed: () => _open(SalesDesk.mailto(plan.name), copy),
              child: Text(copy.emailSales),
            ),
          ],
        );
      },
    );
  }

  Future<void> _open(Uri uri, BillingCopy copy) async {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(copy.salesMissing)));
    }
  }

  String _accountId() {
    final state = context.read<AuthBloc>().state;
    if (state is AuthAuthenticated) return state.user.id;
    return 'guest';
  }
}

class _QuoteDialog extends StatelessWidget {
  const _QuoteDialog({required this.quote, required this.copy});

  final BillingQuote quote;
  final BillingCopy copy;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(copy.quoteTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            quote.number,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          for (final line in quote.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(child: Text(copy.lineLabel(quote, line))),
                  Text(formatRupiah(line.amount)),
                ],
              ),
            ),
          const Divider(),
          Row(
            children: [
              Text(
                copy.total,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Text(
                formatRupiah(quote.amount ?? 0),
                style: const TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            copy.quoteNote,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(copy.close),
        ),
      ],
    );
  }
}
