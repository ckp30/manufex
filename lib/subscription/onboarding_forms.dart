import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/subscription/account_profile.dart';
import 'package:manufex/subscription/data/subscription_api.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class AccountIdentity extends StatelessWidget {
  const AccountIdentity({required this.account, super.key});

  final AccountRecord account;

  @override
  Widget build(BuildContext context) {
    final avatar = googleProfileAvatar(
      account.avatarUrl == null ? null : {'avatar_url': account.avatarUrl},
    );
    final label = account.profileLabel;
    final initial = label.isEmpty ? '?' : label[0].toUpperCase();
    final named =
        account.displayName != null && account.displayName!.trim().isNotEmpty;
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.mintDim,
          backgroundImage: avatar == null ? null : NetworkImage(avatar),
          onBackgroundImageError: avatar == null ? null : (_, _) {},
          child: avatar == null
              ? Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.mint,
                    fontWeight: FontWeight.w800,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                named
                    ? '${account.roleLabel} · ${account.email}'
                    : account.roleLabel,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        _RoleBadge(label: account.roleLabel),
      ],
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.mintDim,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.mint,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class ProfileIcon extends StatelessWidget {
  const ProfileIcon({this.account, super.key});

  final AccountRecord? account;

  @override
  Widget build(BuildContext context) {
    final account = this.account;
    final label = account?.profileLabel ?? 'Profil';
    final mark = _ProfileMark(account: account);
    if (account == null) {
      return Tooltip(message: label, child: mark);
    }
    final named =
        account.displayName != null && account.displayName!.trim().isNotEmpty;
    return PopupMenuButton<void>(
      tooltip: label,
      itemBuilder: (context) => [
        PopupMenuItem<void>(
          enabled: false,
          height: named ? 72 : 56,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(
                account.roleLabel,
                style: const TextStyle(
                  color: AppColors.mint,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (named)
                Text(
                  account.email,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      ],
      child: mark,
    );
  }
}

class _ProfileMark extends StatelessWidget {
  const _ProfileMark({required this.account});

  final AccountRecord? account;

  @override
  Widget build(BuildContext context) {
    final record = account;
    final avatar = record == null
        ? null
        : googleProfileAvatar(
            record.avatarUrl == null ? null : {'avatar_url': record.avatarUrl},
          );
    final label = record?.profileLabel ?? '';
    final initial = label.isEmpty ? null : label[0].toUpperCase();
    return CircleAvatar(
      radius: 16,
      backgroundColor: AppColors.mintDim,
      backgroundImage: avatar == null ? null : NetworkImage(avatar),
      onBackgroundImageError: avatar == null ? null : (_, _) {},
      child: avatar != null
          ? null
          : initial == null
          ? const Icon(Icons.person, size: 18, color: AppColors.mint)
          : Text(
              initial,
              style: const TextStyle(
                color: AppColors.mint,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }
}

class EmailCodeForm extends StatelessWidget {
  const EmailCodeForm({required this.portal, super.key});

  final PortalController portal;

  @override
  Widget build(BuildContext context) {
    final email = portal.account?.email ?? '';
    return _Step(
      kicker: 'Langkah 1 · Verifikasi email',
      title: 'Masukkan kode verifikasi',
      body:
          'Kode dikirim ke $email. Buka email itu, lalu salin kodenya ke sini.',
      child: _CodeEntry(portal: portal),
    );
  }
}

class EmployeePasswordForm extends StatefulWidget {
  const EmployeePasswordForm({required this.portal, super.key});

  final PortalController portal;

  @override
  State<EmployeePasswordForm> createState() => _EmployeePasswordFormState();
}

class _EmployeePasswordFormState extends State<EmployeePasswordForm> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _obscure = true;
  String? _localError;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portal = widget.portal;
    if (portal.passwordReady) {
      return _Step(
        kicker: 'Langkah 2 · Unduh aplikasi',
        title: 'Kata sandi siap',
        body: 'Unduh aplikasi Manufex, lalu masuk dengan NIK / nomor induk karyawan dan kata sandi yang baru dibuat.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: () => launchUrl(
                Uri.parse(appDownloadUrl),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('Unduh aplikasi'),
            ),
            const SizedBox(height: 8),
            Text(
              appDownloadUrl,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: portal.busy ? null : portal.signOut,
              child: const Text('Selesai'),
            ),
          ],
        ),
      );
    }
    return _Step(
      kicker: 'Langkah 1 · Buat kata sandi',
      title: 'Buat kata sandi baru',
      body: 'Setelah kata sandi tersimpan, unduh aplikasi dari tautan di email atau dari langkah berikutnya.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _password,
            obscureText: _obscure,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Kata sandi baru',
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirm,
            obscureText: _obscure,
            autofillHints: const [AutofillHints.newPassword],
            decoration: const InputDecoration(labelText: 'Ulangi kata sandi'),
          ),
          if (_localError != null) ...[
            const SizedBox(height: 8),
            Text(_localError!, style: const TextStyle(color: AppColors.rose)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: portal.busy ? null : _submit,
            child: const Text('Simpan kata sandi'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final password = _password.text;
    final confirm = _confirm.text;
    if (password != confirm) {
      setState(() => _localError = 'Kata sandi tidak sama.');
      return;
    }
    setState(() => _localError = null);
    await widget.portal.setEmployeePassword(password);
  }
}

class _CodeEntry extends StatefulWidget {
  const _CodeEntry({required this.portal});

  final PortalController portal;

  @override
  State<_CodeEntry> createState() => _CodeEntryState();
}

class _CodeEntryState extends State<_CodeEntry> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portal = widget.portal;
    final sent = portal.account?.emailCodeSentAt != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Kode verifikasi'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: portal.busy
              ? null
              : () => portal.verifyEmailCode(_code.text),
          child: const Text('Verifikasi kode'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: portal.busy ? null : portal.resendEmailCode,
          child: Text(sent ? 'Kirim ulang kode' : 'Kirim kode'),
        ),
      ],
    );
  }
}

class CompanyProfileForm extends StatefulWidget {
  const CompanyProfileForm({required this.portal, super.key});

  final PortalController portal;

  @override
  State<CompanyProfileForm> createState() => _CompanyProfileFormState();
}

class _CompanyProfileFormState extends State<CompanyProfileForm> {
  late final TextEditingController _legalName;
  late final TextEditingController _npwp;
  late final TextEditingController _nib;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _province;
  late final TextEditingController _postalCode;
  late final TextEditingController _companyPhone;
  late final TextEditingController _billingEmail;
  late final TextEditingController _contactName;
  late final TextEditingController _contactTitle;
  late final TextEditingController _contactPhone;
  String _entity = 'pt';

  @override
  void initState() {
    super.initState();
    final account = widget.portal.account;
    _legalName = TextEditingController(text: account?.legalName ?? '');
    _npwp = TextEditingController();
    _nib = TextEditingController();
    _address = TextEditingController(text: account?.address ?? '');
    _city = TextEditingController(text: account?.city ?? '');
    _province = TextEditingController(text: account?.province ?? '');
    _postalCode = TextEditingController(text: account?.postalCode ?? '');
    _companyPhone = TextEditingController();
    _billingEmail = TextEditingController(
      text: account?.billingEmail ?? account?.email ?? '',
    );
    _contactName = TextEditingController(
      text: account?.contactName ?? account?.displayName ?? '',
    );
    _contactTitle = TextEditingController(text: account?.contactTitle ?? '');
    _contactPhone = TextEditingController();
    final entity = account?.entityType;
    if (entity != null && companyEntityTypes.containsKey(entity)) {
      _entity = entity;
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _legalName,
      _npwp,
      _nib,
      _address,
      _city,
      _province,
      _postalCode,
      _companyPhone,
      _billingEmail,
      _contactName,
      _contactTitle,
      _contactPhone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portal = widget.portal;
    final account = portal.account;
    return _Step(
      kicker: 'Informasi akun',
      title: 'Lengkapi informasi akun',
      body: 'Nama hukum dan alamat dipakai untuk penagihan. NPWP dan NIB opsional. Telepon yang diisi dikunci di server dan tidak dikembalikan ke aplikasi. Manufex tidak pernah meminta data ini lewat email atau chat.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field(_legalName, 'Nama badan usaha'),
          _menu(
            label: 'Bentuk badan usaha',
            value: _entity,
            items: [
              for (final entry in companyEntityTypes.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) => setState(() => _entity = value ?? 'pt'),
          ),
          _field(
            _npwp,
            'NPWP (opsional)',
            number: true,
            helper: _storedHint('NPWP', account?.npwpHint),
          ),
          _field(
            _nib,
            'NIB (opsional)',
            number: true,
            helper: _storedHint('NIB', account?.nibHint),
          ),
          _field(_address, 'Alamat perusahaan'),
          _field(_city, 'Kota atau kabupaten'),
          _field(_province, 'Provinsi'),
          _field(_postalCode, 'Kode pos', number: true),
          _field(
            _companyPhone,
            'Telepon perusahaan',
            phone: true,
            helper: _storedHint('Telepon', account?.companyPhoneHint),
          ),
          _field(_billingEmail, 'Email penagihan', email: true),
          _field(_contactName, 'Nama penanggung jawab'),
          _field(_contactTitle, 'Jabatan penanggung jawab'),
          _field(
            _contactPhone,
            'Telepon penanggung jawab',
            phone: true,
            helper: _storedHint('Telepon', account?.contactPhoneHint),
          ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: portal.busy ? null : _submit,
            child: const Text('Simpan informasi perusahaan'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() {
    return widget.portal.saveCompany(
      CompanyDraft(
        legalName: _legalName.text,
        entityType: _entity,
        npwp: _npwp.text,
        nib: _nib.text,
        address: _address.text,
        city: _city.text,
        province: _province.text,
        postalCode: _postalCode.text,
        companyPhone: _companyPhone.text,
        billingEmail: _billingEmail.text,
        contactName: _contactName.text,
        contactTitle: _contactTitle.text,
        contactPhone: _contactPhone.text,
      ),
    );
  }
}

class PaymentMethodForm extends StatefulWidget {
  const PaymentMethodForm({required this.portal, super.key});

  final PortalController portal;

  @override
  State<PaymentMethodForm> createState() => _PaymentMethodFormState();
}

class _PaymentMethodFormState extends State<PaymentMethodForm> {
  final _bankName = TextEditingController();
  final _accountHolder = TextEditingController();
  final _accountNumber = TextEditingController();
  final _cardholder = TextEditingController();
  final _lastFour = TextEditingController();
  String _method = 'bank_transfer';
  String _bank = 'BCA';
  String _brand = 'visa';
  late int _term;

  @override
  void initState() {
    super.initState();
    final account = widget.portal.account;
    final method = account?.paymentMethod;
    if (method != null && paymentMethodLabels.containsKey(method)) {
      _method = method;
    }
    final bank = account?.bankName;
    if (bank != null && companyBanks.contains(bank) && bank != 'Lainnya') {
      _bank = bank;
    } else if (bank != null && bank.isNotEmpty) {
      _bank = 'Lainnya';
      _bankName.text = bank;
    }
    _accountHolder.text = account?.accountHolder ?? '';
    final brand = account?.cardBrand;
    if (brand != null && cardBrandLabels.containsKey(brand)) _brand = brand;
    _cardholder.text = account?.cardholderName ?? account?.displayName ?? '';
    _lastFour.text = account?.cardLastFour ?? '';
    final storedTerm = account?.invoiceTermDays;
    _term = invoiceTermLabels.containsKey(storedTerm) ? storedTerm! : 30;
  }

  @override
  void dispose() {
    _bankName.dispose();
    _accountHolder.dispose();
    _accountNumber.dispose();
    _cardholder.dispose();
    _lastFour.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portal = widget.portal;
    return _Step(
      kicker: 'Metode pembayaran',
      title: 'Informasi metode pembayaran',
      body: 'Pilih cara perusahaan membayar langganan. Nomor rekening dikunci di server dan tidak dikembalikan ke aplikasi. Nomor kartu lengkap dan CVV tidak disimpan. Manufex tidak pernah meminta data ini lewat email atau chat.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _menu(
            label: 'Metode pembayaran',
            value: _method,
            items: [
              for (final entry in paymentMethodLabels.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) =>
                setState(() => _method = value ?? 'bank_transfer'),
          ),
          if (_method == 'bank_transfer') ...[
            _menu(
              label: 'Bank',
              value: _bank,
              items: [
                for (final bank in companyBanks)
                  DropdownMenuItem(value: bank, child: Text(bank)),
              ],
              onChanged: (value) => setState(() => _bank = value ?? 'BCA'),
            ),
            if (_bank == 'Lainnya') _field(_bankName, 'Nama bank'),
            _field(_accountHolder, 'Nama pemilik rekening'),
            _field(
              _accountNumber,
              'Nomor rekening',
              number: true,
              helper: _storedHint(
                'Rekening',
                portal.account?.accountNumberHint,
              ),
            ),
          ],
          if (_method == 'card') ...[
            _menu(
              label: 'Merek kartu',
              value: _brand,
              items: [
                for (final entry in cardBrandLabels.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) => setState(() => _brand = value ?? 'visa'),
            ),
            _field(_cardholder, 'Nama pada kartu'),
            _field(_lastFour, '4 digit terakhir', number: true),
            const Text(
              'Pembayaran kartu diselesaikan di gerbang pembayaran.',
              style: TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 12),
          ],
          if (_method == 'invoice')
            _menu(
              label: 'Jangka waktu tagihan',
              value: '$_term',
              items: [
                for (final entry in invoiceTermLabels.entries)
                  DropdownMenuItem(
                    value: '${entry.key}',
                    child: Text(entry.value),
                  ),
              ],
              onChanged: (value) {
                final parsed = int.tryParse(value ?? '');
                if (parsed == null) return;
                setState(() => _term = parsed);
              },
            ),
          FilledButton(
            onPressed: portal.busy ? null : _submit,
            child: const Text('Simpan metode pembayaran'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() {
    final draft = switch (_method) {
      'card' => PaymentDraft.card(
        cardBrand: _brand,
        cardLastFour: _lastFour.text,
        cardholderName: _cardholder.text,
      ),
      'invoice' => PaymentDraft.invoice(invoiceTermDays: _term),
      _ => PaymentDraft.bank(
        bankName: _bank == 'Lainnya' ? _bankName.text : _bank,
        accountHolder: _accountHolder.text,
        accountNumber: _accountNumber.text,
      ),
    };
    return widget.portal.savePayment(draft);
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.kicker,
    required this.title,
    required this.body,
    required this.child,
  });

  final String kicker;
  final String title;
  final String body;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              kicker.toUpperCase(),
              style: const TextStyle(
                color: AppColors.mint,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

Widget _field(
  TextEditingController controller,
  String label, {
  bool number = false,
  bool phone = false,
  bool email = false,
  String? helper,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      keyboardType: email
          ? TextInputType.emailAddress
          : phone
          ? TextInputType.phone
          : number
          ? TextInputType.number
          : TextInputType.text,
      inputFormatters: number ? [FilteringTextInputFormatter.digitsOnly] : null,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
      ),
    ),
  );
}

String? _storedHint(String label, String? hint) {
  if (hint == null) return null;
  return '$label tersimpan, diakhiri $hint. Isi lagi hanya jika ingin mengganti.';
}

Widget _menu({
  required String label,
  required String value,
  required List<DropdownMenuItem<String>> items,
  required ValueChanged<String?> onChanged,
}) {
  final selected = items.any((item) => item.value == value) ? value : null;
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      key: ValueKey('$label-$selected'),
      initialValue: selected,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: onChanged,
    ),
  );
}
