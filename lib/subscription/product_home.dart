import 'package:flutter/material.dart';
import 'package:manufex/app/branding/box_mark.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/billing_service.dart';
import 'package:manufex/features/billing/domain/pricing_plan.dart';
import 'package:manufex/features/billing/domain/sales_desk.dart';
import 'package:manufex/features/billing/domain/standard_plans.dart';
import 'package:manufex/features/billing/presentation/billing_copy.dart';
import 'package:manufex/features/billing/presentation/widgets/billing_cycle_toggle.dart';
import 'package:manufex/features/billing/presentation/widgets/pricing_card.dart';
import 'package:manufex/subscription/onboarding_forms.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:manufex/subscription/portal_messages.dart';
import 'package:url_launcher/url_launcher.dart';

/// Public web home. The product is presented first. Plan tiers follow.
class ProductHome extends StatefulWidget {
  const ProductHome({
    this.portal,
    this.notice,
    this.blockedAppAccess = false,
    super.key,
  });

  final PortalController? portal;
  final String? notice;
  final bool blockedAppAccess;

  @override
  State<ProductHome> createState() => _ProductHomeState();
}

class _ProductHomeState extends State<ProductHome> {
  final _pricingKey = GlobalKey();
  final _accessKey = GlobalKey();
  var _cycle = BillingCycle.monthly;
  String? _intent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 980;
              return Column(
                children: [
                  _Bar(
                    wide: wide,
                    portal: widget.portal,
                    onPricing: () => _reveal(_pricingKey),
                    onAccess: () => _reveal(_accessKey),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1120),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (widget.blockedAppAccess) ...[
                                  const WebAppBlockedBanner(),
                                  const SizedBox(height: 24),
                                ],
                                _Hero(
                                  wide: wide,
                                  onPricing: () => _reveal(_pricingKey),
                                  onAccess: () => _reveal(_accessKey),
                                ),
                                const SizedBox(height: 28),
                                const _Outcomes(),
                                const SizedBox(height: 72),
                                const _Modules(),
                                const SizedBox(height: 72),
                                const _Flow(),
                                const SizedBox(height: 72),
                                _Pricing(
                                  key: _pricingKey,
                                  wide: wide,
                                  cycle: _cycle,
                                  onCycle: (cycle) =>
                                      setState(() => _cycle = cycle),
                                  onChoose: _choose,
                                ),
                                const SizedBox(height: 72),
                                _Access(
                                  key: _accessKey,
                                  portal: widget.portal,
                                  notice: widget.notice,
                                  intent: _intent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _reveal(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  Future<void> _choose(PricingPlan plan) async {
    if (plan.contactSales) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Hubungi Sales'),
          content: const Text(SalesDesk.email),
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
      return;
    }
    setState(() => _intent = plan.name);
    _reveal(_accessKey);
  }
}

class PortalBrandBar extends StatelessWidget {
  const PortalBrandBar({this.actions = const [], super.key});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
      child: Row(
        children: [
          const SizedBox(
            width: 36,
            height: 36,
            child: BoxMark(margin: 0, atmosphere: false),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manufex',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Software',
                  style: TextStyle(
                    color: AppColors.textFaint,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.wide,
    required this.portal,
    required this.onPricing,
    required this.onAccess,
  });

  final bool wide;
  final PortalController? portal;
  final VoidCallback onPricing;
  final VoidCallback onAccess;

  @override
  Widget build(BuildContext context) {
    return PortalBrandBar(
      actions: [
        if (wide) TextButton(onPressed: onPricing, child: const Text('Paket')),
        if (portal != null && portal!.signedIn)
          ProfileIcon(account: portal!.account)
        else
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: onAccess,
            child: const Text('Masuk'),
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.wide,
    required this.onPricing,
    required this.onAccess,
  });

  final bool wide;
  final VoidCallback onPricing;
  final VoidCallback onAccess;

  @override
  Widget build(BuildContext context) {
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Kicker('Aplikasi operasional pabrik'),
        const SizedBox(height: 14),
        Text(
          'Satu kendali untuk produksi, dari lantai pabrik hingga gudang.',
          style: TextStyle(
            color: AppColors.text,
            fontSize: wide ? 40 : 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
            height: 1.12,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Manufex membantu tim operator, QC, gudang, inventori, dan admin bekerja dalam satu alur. Setiap barcode terdaftar menambah isi box. Saat box penuh, box disegel, label QR dicetak ke printer thermal, lalu gudang mencatat penerimaannya.',
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 16,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Pencatatan tetap berjalan di perangkat karyawan, lalu data pabrik tersinkron otomatis saat terhubung. Aplikasi operasional tersedia di ponsel Android & iOS, sementara halaman web ini khusus untuk portal langganan.',
          style: TextStyle(
            color: AppColors.textFaint,
            fontSize: 14,
            height: 1.45,
          ),
        ),
      ],
    );
    final lihatPaket = FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: Size(wide ? 148 : double.infinity, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22),
      ),
      onPressed: onPricing,
      child: const Text('Lihat paket'),
    );
    final masuk = OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: Size(wide ? 0 : double.infinity, 48),
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: onAccess,
      child: const Text('Masuk & kelola langganan'),
    );
    final actions = wide
        ? Wrap(spacing: 12, runSpacing: 12, children: [lihatPaket, masuk])
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [lihatPaket, const SizedBox(height: 12), masuk],
          );
    final preview = const _FloorPreview();
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          copy,
          const SizedBox(height: 24),
          actions,
          const SizedBox(height: 32),
          preview,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [copy, const SizedBox(height: 28), actions],
          ),
        ),
        const SizedBox(width: 48),
        preview,
      ],
    );
  }
}

class _FloorPreview extends StatelessWidget {
  const _FloorPreview();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundLift,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.border),
      ),
      child: const SizedBox(
        width: 320,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: BoxMark(margin: 0, atmosphere: false),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Produksi',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Spacer(),
                  _StatusPill('Berjalan', AppColors.mint, AppColors.mintDim),
                ],
              ),
              SizedBox(height: 16),
              _PreviewCard(
                label: 'Target',
                value: '1.200 / 2.000',
                detail: 'WO-1042 · 60%',
                accent: AppColors.amber,
              ),
              SizedBox(height: 10),
              _PreviewCard(
                label: 'Isi box',
                value: '18 / 24',
                detail: 'B-014 · karton terbuka',
                accent: AppColors.mint,
              ),
              SizedBox(height: 14),
              Text(
                'Riwayat box',
                style: TextStyle(
                  color: AppColors.textFaint,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8),
              _BoxRow('B-014', '18', 'Sedang dikemas', AppColors.amber),
              _BoxRow('B-013', '24', 'Siap dikemas', AppColors.mint),
              _BoxRow('B-012', '24', 'Selesai', AppColors.indigo),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.accent,
  });

  final String label;
  final String value;
  final String detail;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textFaint,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: label == 'Target' ? 0.6 : 0.75,
                minHeight: 6,
                backgroundColor: AppColors.surfaceHigh,
                color: accent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              detail,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoxRow extends StatelessWidget {
  const _BoxRow(this.number, this.qty, this.status, this.color);

  final String number;
  final String qty;
  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            number,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Text(qty, style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: _StatusPill(status, color, AppColors.surfaceHigh),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.label, this.color, this.background);

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _Outcomes extends StatelessWidget {
  const _Outcomes();

  @override
  Widget build(BuildContext context) {
    const items = [
      ('Hitung per unit', 'Setiap barcode terdaftar menambah satu isi box.'),
      ('Segel dan label', 'Box penuh disegel, diberi QR, dan siap dicetak thermal.'),
      ('Mutu', 'Hasil produksi, tolakan, dan laporan kualitas tercatat rapi.'),
      ('Gudang', 'Penerimaan tercatat lengkap, termasuk alasan jika ada selisih.'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 800 ? 4 : 1;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(width: width, child: _Outcome(item.$1, item.$2)),
          ],
        );
      },
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome(this.title, this.body);

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Modules extends StatelessWidget {
  const _Modules();

  static const _items = [
    _Module(
      Icons.qr_code_scanner_rounded,
      'Produksi',
      'Pantau work order, target, kemasan, dan box aktif dalam satu layar.',
      AppColors.mint,
    ),
    _Module(
      Icons.fact_check_rounded,
      'Kendali mutu',
      'Periksa hasil produksi, catat tolakan, dan akses laporan kualitas dengan mudah.',
      AppColors.indigo,
    ),
    _Module(
      Icons.warehouse_rounded,
      'Gudang',
      'Kelola penerimaan, stok, dan pengiriman berdasarkan box dari lantai produksi.',
      AppColors.amber,
    ),
    _Module(
      Icons.admin_panel_settings_rounded,
      'Admin pabrik',
      'Atur katalog barcode yang valid dan kelola karyawan sesuai paket langganan.',
      AppColors.mint,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 800;
        final cards = [for (final item in _items) _ModuleCard(item)];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Kicker('Di dalam aplikasi'),
            const SizedBox(height: 12),
            const Text(
              'Empat peran, satu alur barang.',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Setiap peran punya tampilan sendiri, dengan pengalaman yang konsisten seperti di aplikasi ponsel.',
              style: TextStyle(color: AppColors.textMuted, height: 1.45),
            ),
            const SizedBox(height: 24),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final card in cards)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: card,
                      ),
                    ),
                ],
              )
            else
              for (final card in cards) ...[card, const SizedBox(height: 12)],
          ],
        );
      },
    );
  }
}

class _Module {
  const _Module(this.icon, this.title, this.body, this.accent);

  final IconData icon;
  final String title;
  final String body;
  final Color accent;
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard(this.item);

  final _Module item;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: item.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(item.icon, color: item.accent, size: 20),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              item.title,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.body,
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _Flow extends StatelessWidget {
  const _Flow();

  static const _steps = [
    (
      '01',
      'Tentukan pekerjaan',
      'Pilih work order dan kemasan sebelum proses hitung dimulai.',
    ),
    (
      '02',
      'Hitung di lantai',
      'Setiap barcode terdaftar menambah satu unit ke box yang sedang aktif.',
    ),
    (
      '03',
      'Segel dan cetak',
      'Box penuh disegel, diberi kode QR, lalu label dicetak ke printer thermal.',
    ),
    (
      '04',
      'Terima di gudang',
      'Gudang mencatat jumlah penerimaan. Jika ada selisih, alasannya wajib dicatat.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Kicker('Alur operasi'),
        const SizedBox(height: 12),
        const Text(
          'Dari scan pertama hingga box diterima.',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 24),
        for (final step in _steps) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  step.$1,
                  style: const TextStyle(
                    color: AppColors.mint,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.$2,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.$3,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
        ],
      ],
    );
  }
}

class _Pricing extends StatelessWidget {
  const _Pricing({
    required this.wide,
    required this.cycle,
    required this.onCycle,
    required this.onChoose,
    super.key,
  });

  final bool wide;
  final BillingCycle cycle;
  final ValueChanged<BillingCycle> onCycle;
  final ValueChanged<PricingPlan> onChoose;

  @override
  Widget build(BuildContext context) {
    const copy = BillingCopy(true);
    final billing = BillingService();
    final plans = standardPlans(indonesian: true);
    final cards = [
      for (final plan in plans)
        PricingCard(
          plan: plan,
          cycle: cycle,
          copy: copy,
          billing: billing,
          onPressed: () => onChoose(plan),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Kicker('Paket langganan'),
        const SizedBox(height: 12),
        const Text(
          'Pilih paket sesuai skala pabrik Anda.',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Sesuaikan kuota dengan kebutuhan tim. Harga ditampilkan dalam Rupiah dan paket dapat diaktifkan setelah Anda masuk.',
          style: TextStyle(color: AppColors.textMuted, height: 1.45),
        ),
        const SizedBox(height: 24),
        Center(
          child: BillingCycleToggle(
            cycle: cycle,
            copy: copy,
            onChanged: onCycle,
          ),
        ),
        const SizedBox(height: 24),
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
  }
}

class _Access extends StatelessWidget {
  const _Access({required this.portal, this.notice, this.intent, super.key});

  final PortalController? portal;
  final String? notice;
  final String? intent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Kicker('Langkah berikutnya'),
            const SizedBox(height: 12),
            const Text(
              'Masuk dan aktifkan paket Anda.',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Masuk dengan Google. Kami akan mengirim kode verifikasi ke email Anda, lalu Anda dapat melanjutkan pengisian data perusahaan dan pembayaran.',
              style: TextStyle(color: AppColors.textMuted, height: 1.45),
            ),
            const SizedBox(height: 20),
            _panel(),
          ],
        ),
      ),
    );
  }

  Widget _panel() {
    final notice = this.notice;
    if (notice != null) {
      return Text(notice, style: const TextStyle(color: AppColors.textMuted));
    }
    final portal = this.portal;
    if (portal == null) return const SizedBox.shrink();
    if (portal.signedIn && portal.stage == PortalStage.signedOut) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (portal.error != null) ...[
            Text(
              signInErrorText(portal.error!),
              style: const TextStyle(color: AppColors.rose),
            ),
            const SizedBox(height: 12),
          ],
          if (portal.busy)
            const Center(child: CircularProgressIndicator())
          else if (portal.error == null)
            const Text(
              'Sesi Anda sudah aktif, tetapi akun langganan belum siap. Silakan muat ulang halaman.',
              style: TextStyle(color: AppColors.textMuted),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (portal.error != null) ...[
          Text(
            signInErrorText(portal.error!),
            style: const TextStyle(color: AppColors.rose),
          ),
          const SizedBox(height: 12),
        ],
        if (intent != null) ...[
          Text(
            'Anda memilih paket $intent. Masuk dengan Google untuk melanjutkan aktivasi.',
            style: const TextStyle(color: AppColors.mint, height: 1.4),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton(
          onPressed: portal.busy ? null : portal.signInWithGoogle,
          child: const Text('Masuk dengan Google'),
        ),
      ],
    );
  }
}

class _Kicker extends StatelessWidget {
  const _Kicker(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: AppColors.mint,
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
      ),
    );
  }
}

class WebAppBlockedBanner extends StatelessWidget {
  const WebAppBlockedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.45)),
      ),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.smartphone_rounded,
              color: AppColors.amber,
              size: 22,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                webFloorAppBlockedMessage,
                style: TextStyle(
                  color: AppColors.text,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
