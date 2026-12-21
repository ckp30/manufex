import 'package:manufex/features/billing/domain/pricing_plan.dart';

/// Prices match `pricing_plans` in supabase/migrations/20251201000001_schema.sql.
/// Copy follows the app language. The database stores the Indonesian catalog.
List<PricingPlan> standardPlans({required bool indonesian}) {
  return [
    PricingPlan(
      id: 'starter',
      name: 'Starter',
      description: indonesian
          ? 'Untuk satu pabrik yang baru mulai menghitung produksi.'
          : 'For one plant that is starting to count production.',
      priceMonthly: 0,
      priceYearly: 0,
      maxTransactionsPerDay: 100,
      maxEmployees: 5,
      features: indonesian
          ? const [
              'Hingga 100 transaksi per hari',
              'Hingga 5 karyawan',
              'Modul produksi, mutu, dan gudang',
              'Satu pabrik',
            ]
          : const [
              'Up to 100 transactions a day',
              'Up to 5 employees',
              'Production, quality, and warehouse',
              'One plant',
            ],
    ),
    PricingPlan(
      id: 'pro',
      name: 'Pro',
      description: indonesian
          ? 'Untuk pabrik yang sudah berjalan dan butuh kuota harian lebih besar.'
          : 'For a running plant that needs a higher daily quota.',
      priceMonthly: 490000,
      priceYearly: 5880000,
      maxTransactionsPerDay: 2500,
      maxEmployees: 40,
      highlighted: true,
      features: indonesian
          ? const [
              'Hingga 2500 transaksi per hari',
              'Hingga 40 karyawan',
              'Semua yang ada di Starter',
              'Laporan harian',
              'Dukungan prioritas',
            ]
          : const [
              'Up to 2,500 transactions a day',
              'Up to 40 employees',
              'Everything in Starter',
              'Daily reports',
              'Priority support',
            ],
    ),
    PricingPlan(
      id: 'enterprise',
      name: 'Enterprise',
      description: indonesian
          ? 'Untuk beberapa pabrik. Harga mengikuti perjanjian.'
          : 'For several plants. The price follows an agreement.',
      priceMonthly: null,
      priceYearly: null,
      maxTransactionsPerDay: null,
      maxEmployees: null,
      contactSales: true,
      features: indonesian
          ? const [
              'Transaksi tanpa batas harian',
              'Karyawan tanpa batas',
              'Beberapa pabrik',
              'Harga sesuai perjanjian',
              'Dukungan khusus',
            ]
          : const [
              'No daily transaction cap',
              'Unlimited employees',
              'Several plants',
              'Price by agreement',
              'Dedicated support',
            ],
    ),
  ];
}
