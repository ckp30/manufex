import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/billing_quote.dart';
import 'package:manufex/features/billing/domain/billing_service.dart';
import 'package:manufex/features/billing/domain/plan_subscription.dart';
import 'package:manufex/features/billing/domain/standard_plans.dart';
import 'package:manufex/features/billing/presentation/billing_copy.dart';
import 'package:manufex/features/billing/presentation/pages/pricing_page.dart';

void main() {
  final plans = standardPlans(indonesian: true);
  final starter = plans.singleWhere((plan) => plan.id == 'starter');
  final pro = plans.singleWhere((plan) => plan.id == 'pro');
  final enterprise = plans.singleWhere((plan) => plan.id == 'enterprise');
  final billing = BillingService(now: () => DateTime(2026, 10, 16));

  PlanSubscription current(String planId, BillingCycle cycle) {
    return PlanSubscription(
      accountId: 'plant-1',
      planId: planId,
      cycle: cycle,
      periodStart: DateTime(2026, 10, 1),
      periodEnd: DateTime(2026, 11, 1),
    );
  }

  test('yearly price is the list price minus 20 percent', () {
    expect(billing.periodPrice(pro, BillingCycle.monthly), 490000);
    expect(billing.periodPrice(pro, BillingCycle.yearly), 4704000);
    expect(billing.periodPrice(enterprise, BillingCycle.yearly), isNull);
  });

  test('mid-cycle upgrade charges only the remaining days', () {
    final quote = billing.createQuote(
      accountId: 'plant-1',
      plan: pro,
      cycle: BillingCycle.monthly,
      current: current('starter', BillingCycle.monthly),
      currentPlan: starter,
      asOf: DateTime(2026, 10, 16),
    );

    expect(quote.contactSales, isFalse);
    expect(quote.amount, 252903);
    expect(quote.lines.single.kind, BillingLineKind.proratedPeriod);
    expect(quote.lines.single.remainingDays, 16);
    expect(quote.toJson()['plan_id'], 'pro');
  });

  test('switching to yearly keeps the unused monthly credit', () {
    final quote = billing.createQuote(
      accountId: 'plant-1',
      plan: pro,
      cycle: BillingCycle.yearly,
      current: current('pro', BillingCycle.monthly),
      currentPlan: pro,
      asOf: DateTime(2026, 10, 16),
    );

    expect(quote.amount, 4704000 - 252903);
    expect(quote.lines.last.kind, BillingLineKind.credit);
    expect(quote.lines.last.amount, -252903);
  });

  test('enterprise asks sales instead of pricing the change', () {
    final quote = billing.createQuote(
      accountId: 'plant-1',
      plan: enterprise,
      cycle: BillingCycle.yearly,
      current: current('pro', BillingCycle.monthly),
      currentPlan: pro,
    );

    expect(quote.contactSales, isTrue);
    expect(quote.amount, isNull);
    expect(quote.lines, isEmpty);
  });

  test('the floor app does not host the subscription portal', () {
    expect(
      redirectForAuth(
        authState: const AuthUnauthenticated(),
        location: '/pricing',
      ),
      AppRoutes.login,
    );
    expect(
      redirectForAuth(
        authState: AuthAuthenticated(
          User(id: '1', name: 'A', username: 'a', role: UserRole.operator),
        ),
        location: '/pricing',
      ),
      AppRoutes.unauthorized,
    );
  });

  testWidgets('yearly toggle shows the 20 percent price', (tester) async {
    tester.view.physicalSize = const Size(1400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: AppStringsHost(
          strings: const AppStrings(true),
          child: const PricingPage(),
        ),
      ),
    );

    expect(find.text('Rekomendasi'), findsOneWidget);
    expect(find.text('Hubungi Sales'), findsOneWidget);
    expect(find.text('Rp 5.880.000'), findsNothing);

    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();

    expect(find.text('Hemat 20%'), findsOneWidget);
    expect(find.text('Rp 5.880.000'), findsOneWidget);
    expect(find.text('Rp 4.704.000 / tahun'), findsOneWidget);
  });
}
