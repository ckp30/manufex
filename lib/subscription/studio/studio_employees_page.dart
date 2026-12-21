import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/subscription/data/subscription_api.dart';
import 'package:manufex/subscription/portal_controller.dart';

class StudioEmployeesPage extends StatefulWidget {
  const StudioEmployeesPage({required this.portal, super.key});

  final PortalController portal;

  @override
  State<StudioEmployeesPage> createState() => _StudioEmployeesPageState();
}

class _StudioEmployeesPageState extends State<StudioEmployeesPage> {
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
            if (portal.employees.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Belum ada karyawan. Daftarkan operator agar bisa masuk dengan NIK di aplikasi lantai.',
                  style: TextStyle(color: AppColors.textMuted, height: 1.4),
                ),
              ),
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
                      '${roleLabel(employee.role)} · ${employee.email}',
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
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Tambah karyawan',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: number,
              decoration: const InputDecoration(
                labelText: 'Nomor induk karyawan',
              ),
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
                  value: 'water_spider',
                  child: Text('Water spider'),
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
                DropdownMenuItem(value: 'sales', child: Text('Sales')),
                DropdownMenuItem(value: 'ppic', child: Text('PPIC')),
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
        ),
      ),
    );
  }
}

String roleLabel(String role) {
  return switch (role) {
    'operator' => 'Operator produksi',
    'water_spider' => 'Water spider',
    'warehouse_staff' => 'Staf gudang',
    'quality_control' => 'Kendali mutu',
    'admin' => 'Admin',
    'inventory' => 'Inventory',
    'sales' => 'Sales',
    'ppic' => 'PPIC',
    _ => role,
  };
}
