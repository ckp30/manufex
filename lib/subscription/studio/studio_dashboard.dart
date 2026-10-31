import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/subscription/portal_controller.dart';

class StudioDashboardPage extends StatefulWidget {
  const StudioDashboardPage({required this.portal, super.key});

  final PortalController portal;

  @override
  State<StudioDashboardPage> createState() => _StudioDashboardPageState();
}

class _StudioDashboardPageState extends State<StudioDashboardPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    )..forward();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portal = widget.portal;
    final plan = portal.plan;
    final cap = plan?.maxEmployees;
    final quotaLabel = cap == null
        ? '${portal.employees.length} karyawan'
        : '${portal.employees.length} / $cap slot';
    final pending = portal.pendingInvites;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'MANUFEX STUDIO',
          style: TextStyle(
            color: AppColors.mint,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Halo${portal.account?.displayName == null || portal.account!.displayName!.trim().isEmpty ? '' : ', ${portal.account!.displayName}'}',
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Ringkasan akun pabrik, kuota tim, dan akses aplikasi lantai.',
          style: TextStyle(color: AppColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final cards = [
              _Stagger(
                animation: _motion,
                begin: 0,
                end: 0.45,
                child: _MetricCard(
                  label: 'Paket aktif',
                  value: plan?.name ?? '—',
                  detail: plan == null
                      ? 'Belum ada paket'
                      : 'Siklus ${portal.cycle.name}',
                  icon: Icons.workspace_premium_outlined,
                  onTap: () => portal.openStudio(StudioSection.plan),
                ),
              ),
              _Stagger(
                animation: _motion,
                begin: 0.08,
                end: 0.55,
                child: _MetricCard(
                  label: 'Karyawan',
                  value: quotaLabel,
                  detail: portal.canRegister
                      ? 'Masih bisa menambah'
                      : 'Kuota penuh',
                  icon: Icons.groups_outlined,
                  onTap: () => portal.openStudio(StudioSection.employees),
                ),
              ),
              _Stagger(
                animation: _motion,
                begin: 0.16,
                end: 0.65,
                child: _MetricCard(
                  label: 'Undangan tertunda',
                  value: '$pending',
                  detail: pending == 0
                      ? 'Semua tautan terkirim'
                      : 'Perlu kirim ulang email',
                  icon: Icons.mark_email_unread_outlined,
                  onTap: () => portal.openStudio(StudioSection.employees),
                ),
              ),
              _Stagger(
                animation: _motion,
                begin: 0.24,
                end: 0.75,
                child: _MetricCard(
                  label: 'Perusahaan',
                  value: portal.account?.legalName?.trim().isNotEmpty == true
                      ? portal.account!.legalName!
                      : 'Lengkapi profil',
                  detail: portal.account?.companyComplete == true
                      ? 'Profil tersimpan'
                      : 'Data perusahaan belum lengkap',
                  icon: Icons.apartment_outlined,
                  onTap: () => portal.openStudio(StudioSection.company),
                ),
              ),
            ];
            if (wide) {
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final card in cards)
                    SizedBox(
                      width: (constraints.maxWidth - 14) / 2,
                      child: card,
                    ),
                ],
              );
            }
            return Column(
              children: [
                for (final card in cards) ...[
                  card,
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        _Stagger(
          animation: _motion,
          begin: 0.35,
          end: 0.9,
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Langkah cepat',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Daftarkan karyawan, kirim tautan kata sandi, lalu unduh APK untuk lantai produksi.',
                    style: TextStyle(color: AppColors.textMuted, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: portal.canRegister
                            ? () =>
                                  portal.openStudio(StudioSection.employees)
                            : null,
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('Tambah karyawan'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            portal.openStudio(StudioSection.analytics),
                        icon: const Icon(Icons.insights_outlined),
                        label: const Text('Analisis produksi'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            portal.openStudio(StudioSection.downloads),
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Unduh aplikasi'),
                      ),
                      TextButton(
                        onPressed: () =>
                            portal.openStudio(StudioSection.plan),
                        child: const Text('Lihat paket'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.mintDim,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.mint),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: const TextStyle(
                        color: AppColors.textFaint,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stagger extends StatelessWidget {
  const _Stagger({
    required this.animation,
    required this.begin,
    required this.end,
    required this.child,
  });

  final AnimationController animation;
  final double begin;
  final double end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(begin, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
