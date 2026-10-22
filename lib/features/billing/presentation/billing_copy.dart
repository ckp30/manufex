import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/billing_quote.dart';

class BillingCopy {
  const BillingCopy(this.indonesian);

  final bool indonesian;

  String get title => indonesian ? 'Paket harga' : 'Pricing';
  String get subtitle => indonesian
      ? 'Pilih kuota harian untuk pabrik Anda. Pemindaian di lantai tidak menunggu paket ini.'
      : 'Choose a daily quota for your plant. Floor scanning does not wait on this plan.';
  String get monthly => indonesian ? 'Bulanan' : 'Monthly';
  String get yearly => indonesian ? 'Tahunan' : 'Yearly';
  String get saveYearly => indonesian ? 'Hemat 20%' : 'Save 20%';
  String get recommended => indonesian ? 'Rekomendasi' : 'Recommended';
  String get free => indonesian ? 'Gratis' : 'Free';
  String get custom => indonesian ? 'Sesuai perjanjian' : 'By agreement';
  String get perMonth => indonesian ? '/ bulan' : '/ month';
  String get perYear => indonesian ? '/ tahun' : '/ year';
  String get choose => indonesian ? 'Pilih paket' : 'Choose plan';
  String get contactSales => indonesian ? 'Hubungi Sales' : 'Contact sales';
  String get unlimited => indonesian ? 'Tanpa batas harian' : 'No daily cap';
  String dailyCap(int count) =>
      indonesian ? '$count transaksi / hari' : '$count transactions / day';
  String get quoteTitle => indonesian ? 'Penawaran' : 'Quotation';
  String get quoteNote => indonesian
      ? 'Ini penawaran, bukan faktur pajak. Pembayaran dilakukan di gerbang pembayaran.'
      : 'This is a quotation, not a tax invoice. Payment happens at the gateway.';
  String get close => indonesian ? 'Tutup' : 'Close';
  String get emailSales => indonesian ? 'Email sales' : 'Email sales';
  String get whatsAppSales => 'WhatsApp';
  String get salesMissing => indonesian
      ? 'Tautan sales belum bisa dibuka di perangkat ini.'
      : 'The sales link could not be opened on this device.';
  String get total => 'Total';

  String cycleName(BillingCycle cycle) {
    return cycle == BillingCycle.monthly ? monthly : yearly;
  }

  String lineLabel(BillingQuote quote, BillingQuoteLine line) {
    final cycle = cycleName(quote.cycle).toLowerCase();
    return switch (line.kind) {
      BillingLineKind.period => '${quote.planName} · $cycle',
      BillingLineKind.proratedPeriod =>
        '${quote.planName} · $cycle · ${line.remainingDays}/${line.periodDays}',
      BillingLineKind.credit =>
        indonesian
            ? 'Kredit sisa ${line.creditPlanName}'
            : 'Unused ${line.creditPlanName} credit',
    };
  }
}

String formatRupiah(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final groups = <String>[];
  for (var end = digits.length; end > 0; end -= 3) {
    final start = end - 3 < 0 ? 0 : end - 3;
    groups.add(digits.substring(start, end));
  }
  final body = groups.reversed.join('.');
  return negative ? '-Rp $body' : 'Rp $body';
}
