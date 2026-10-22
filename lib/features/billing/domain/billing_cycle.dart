enum BillingCycle { monthly, yearly }

extension BillingCycleWire on BillingCycle {
  String get wire => this == BillingCycle.monthly ? 'monthly' : 'yearly';

  static BillingCycle parse(String value) {
    return value == 'yearly' ? BillingCycle.yearly : BillingCycle.monthly;
  }
}
