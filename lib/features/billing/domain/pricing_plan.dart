class PricingPlan {
  const PricingPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.priceMonthly,
    required this.priceYearly,
    required this.maxTransactionsPerDay,
    required this.maxEmployees,
    required this.features,
    this.highlighted = false,
    this.contactSales = false,
  });

  final String id;
  final String name;
  final String description;

  /// Whole rupiah. Null means the price is agreed with sales.
  final int? priceMonthly;

  /// Twelve-month list price before the yearly discount. Null for a custom plan.
  final int? priceYearly;

  /// Null means the plan has no daily cap.
  final int? maxTransactionsPerDay;

  /// Null means the plan does not limit registered employees.
  final int? maxEmployees;
  final List<String> features;
  final bool highlighted;
  final bool contactSales;

  bool get customPrice => priceMonthly == null;
}
