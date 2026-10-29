import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/features/billing/domain/billing_service.dart';
import 'package:manufex/features/billing/domain/pricing_plan.dart';
import 'package:manufex/features/billing/domain/sales_desk.dart';
import 'package:manufex/features/billing/domain/standard_plans.dart';
import 'package:manufex/features/billing/presentation/billing_copy.dart';
import 'package:manufex/features/billing/presentation/widgets/billing_cycle_toggle.dart';
import 'package:manufex/features/billing/presentation/widgets/pricing_card.dart';
import 'package:manufex/subscription/data/subscription_api.dart';
import 'package:manufex/subscription/onboarding_forms.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:manufex/subscription/portal_messages.dart';
import 'package:manufex/subscription/product_home.dart';
import 'package:url_launcher/url_launcher.dart';

class PortalPage extends StatelessWidget {
  const PortalPage({
    required this.portal,
    this.blockedAppAccess = false,
    super.key,
  });

  final PortalController? portal;
  final bool blockedAppAccess;

  @override
  Widget build(BuildContext context) {
    final portal = this.portal;
    if (portal == null) {
      return ProductHome(
        notice: 'Portal ini membutuhkan SUPABASE_URL dan SUPABASE_ANON_KEY.',
        blockedAppAccess: blockedAppAccess,
      );
    }
    return ListenableBuilder(
      listenable: portal,
      builder: (context, _) {
        return switch (portal.stage) {
          PortalStage.signedOut => ProductHome(
            portal: portal,
            blockedAppAccess: blockedAppAccess,
          ),
          _ => _Workspace(
            portal: portal,
            blockedAppAccess: blockedAppAccess,
          ),
        };
      },
    );
  }
}

class _Workspace extends StatelessWidget {
  const _Workspace({
    required this.portal,
    this.blockedAppAccess = false,
  });

  final PortalController portal;
  final bool blockedAppAccess;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              PortalBrandBar(
                actions: [
                  if (portal.signedIn) ...[
                    ProfileIcon(account: portal.account),
                    const SizedBox(width: 4),
                  ],
                  TextButton(
                    onPressed: portal.busy ? null : portal.signOut,
                    child: const Text('Keluar'),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1080),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (blockedAppAccess) ...[
                              const WebAppBlockedBanner(),
                              const SizedBox(height: 20),
                            ],
                            if (portal.account != null) ...[
                              AccountIdentity(account: portal.account!),
                              const SizedBox(height: 20),
                            ],
                            if (portal.error != null) ...[
                              Text(
                                _stageError(portal.stage, portal.error!),
                                style: const TextStyle(color: AppColors.rose),
                              ),
                              const SizedBox(height: 16),
                            ],
                            switch (portal.stage) {
                              PortalStage.verifyEmail => EmailCodeForm(
                                portal: portal,
                              ),
                              PortalStage.companyProfile => CompanyProfileForm(
                                portal: portal,
                              ),
                              PortalStage.paymentMethod => PaymentMethodForm(
                                portal: portal,
                              ),
                              PortalStage.choosePlan => _PlanPicker(
                                portal: portal,
                              ),
                              PortalStage.employees => _Employees(
                                portal: portal,
                              ),
                              PortalStage.setPassword => EmployeePasswordForm(
                                portal: portal,
                              ),
                              PortalStage.signedOut => const SizedBox.shrink(),
                            },
                          ],
                        ),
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

class _PlanPicker extends StatelessWidget {
  const _PlanPicker({required this.portal});

  final PortalController portal;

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
            const Text(
              'AKUN PABRIK',
              style: TextStyle(
                color: AppColors.mint,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Aktifkan paket untuk tim Anda.',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Akun sudah dibuat. Pilih paket untuk membuka pendaftaran karyawan.',
              style: TextStyle(color: AppColors.textMuted, height: 1.4),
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

class _Employees extends StatefulWidget {
  const _Employees({required this.portal});

  final PortalController portal;

  @override
  State<_Employees> createState() => _EmployeesState();
}

class _EmployeesState extends State<_Employees> {
  final _number = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  var _role = 'operator';
  String? _formError;

  @override
  void dispose() {
    _number.dispose();
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portal = widget.portal;
    final plan = portal.plan;
    final cap = plan?.maxEmployees;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 880 && portal.canRegister;
        final roster = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final employee in portal.employees)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: AppColors.surface,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: ListTile(
                    title: Text(
                      '${employee.name} · ${employee.employeeNumber}',
                    ),
                    subtitle: Text(
                      '${_roleLabel(employee.role)} · ${employee.email}',
                    ),
                    trailing: employee.linkSent
                        ? const Icon(
                            Icons.mark_email_read,
                            color: AppColors.mint,
                          )
                        : TextButton(
                            onPressed: portal.busy
                                ? null
                                : () => portal.resendAppLink(employee),
                            child: const Text('Kirim ulang'),
                          ),
                  ),
                ),
              ),
          ],
        );
        final form = portal.canRegister
            ? _EmployeeForm(
                portal: portal,
                role: _role,
                formError: _formError,
                number: _number,
                name: _name,
                email: _email,
                phone: _phone,
                onRole: (value) => setState(() => _role = value),
                onSubmit: _submit,
              )
            : const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Batas karyawan pada paket ini sudah tercapai.',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'TIM PABRIK',
              style: TextStyle(
                color: AppColors.mint,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              cap == null
                  ? '${portal.employees.length} karyawan · tanpa batas'
                  : '${portal.employees.length} dari $cap karyawan',
              style: const TextStyle(
                color: AppColors.mint,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Paket ${plan?.name ?? ''}. Satu email berisi tautan buat kata sandi, lalu unduh aplikasi: $appDownloadUrl',
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: roster),
                  const SizedBox(width: 20),
                  Expanded(child: form),
                ],
              )
            else ...[
              roster,
              const SizedBox(height: 12),
              form,
            ],
          ],
        );
      },
    );
  }

  Future<void> _submit() async {
    final number = _number.text.trim();
    final name = _name.text.trim();
    final email = _email.text.trim();
    final phone = _phone.text.trim();
    if (number.isEmpty ||
        name.isEmpty ||
        !email.contains('@') ||
        phone.length < 8) {
      setState(
        () => _formError = 'Lengkapi nomor induk, nama, email, dan telepon.',
      );
      return;
    }
    setState(() => _formError = null);
    final sent = await widget.portal.registerEmployee(
      employeeNumber: number,
      name: name,
      role: _role,
      email: email,
      phone: phone,
    );
    if (sent) {
      _number.clear();
      _name.clear();
      _email.clear();
      _phone.clear();
    }
  }
}

class _EmployeeForm extends StatelessWidget {
  const _EmployeeForm({
    required this.portal,
    required this.role,
    required this.formError,
    required this.number,
    required this.name,
    required this.email,
    required this.phone,
    required this.onRole,
    required this.onSubmit,
  });

  final PortalController portal;
  final String role;
  final String? formError;
  final TextEditingController number;
  final TextEditingController name;
  final TextEditingController email;
  final TextEditingController phone;
  final ValueChanged<String> onRole;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: number,
          decoration: const InputDecoration(labelText: 'Nomor induk karyawan'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Nama'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: role,
          decoration: const InputDecoration(labelText: 'Peran'),
          items: const [
            DropdownMenuItem(
              value: 'operator',
              child: Text('Operator produksi'),
            ),
            DropdownMenuItem(
              value: 'warehouse_staff',
              child: Text('Staf gudang'),
            ),
            DropdownMenuItem(
              value: 'quality_control',
              child: Text('Kendali mutu'),
            ),
            DropdownMenuItem(value: 'admin', child: Text('Admin')),
            DropdownMenuItem(value: 'inventory', child: Text('Inventory')),
          ],
          onChanged: portal.busy
              ? null
              : (value) => onRole(value ?? 'operator'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Nomor telepon'),
        ),
        if (formError != null) ...[
          const SizedBox(height: 8),
          Text(formError!, style: const TextStyle(color: AppColors.rose)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: portal.busy ? null : onSubmit,
          child: const Text('Daftarkan karyawan'),
        ),
      ],
    );
  }
}

String _stageError(PortalStage stage, String error) {
  if (stage == PortalStage.verifyEmail) return verificationErrorText(error);
  return portalErrorText(error);
}

String _roleLabel(String role) {
  return switch (role) {
    'warehouse_staff' => 'Staf gudang',
    'quality_control' => 'Kendali mutu',
    'admin' => 'Admin',
    'inventory' => 'Inventory',
    _ => 'Operator produksi',
  };
}
