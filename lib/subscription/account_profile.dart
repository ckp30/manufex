/// Google account fields Supabase copies into user metadata after OAuth.
String? googleProfileName(Map<String, dynamic>? metadata) {
  if (metadata == null) return null;
  final value = metadata['full_name'] ?? metadata['name'];
  if (value is! String) return null;
  final name = value.trim();
  if (name.isEmpty) return null;
  return name;
}

/// Only https images are shown. A page address is not an avatar.
String? googleProfileAvatar(Map<String, dynamic>? metadata) {
  if (metadata == null) return null;
  final value = metadata['avatar_url'] ?? metadata['picture'];
  if (value is! String) return null;
  final uri = Uri.tryParse(value.trim());
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
  return value.trim();
}

const companyEntityTypes = <String, String>{
  'pt': 'Perseroan Terbatas (PT)',
  'cv': 'CV',
  'firma': 'Firma',
  'ud': 'Usaha Dagang (UD)',
  'yayasan': 'Yayasan',
  'koperasi': 'Koperasi',
  'perorangan': 'Perseroan Perorangan',
};

const paymentMethodLabels = <String, String>{
  'bank_transfer': 'Transfer bank',
  'card': 'Kartu debit atau kredit',
  'invoice': 'Tagihan',
};

const companyBanks = <String>[
  'BCA',
  'Bank Mandiri',
  'BNI',
  'BRI',
  'BTN',
  'BSI',
  'CIMB Niaga',
  'Permata',
  'Danamon',
  'OCBC',
  'Jago',
  'SeaBank',
  'Lainnya',
];

const cardBrandLabels = <String, String>{
  'visa': 'Visa',
  'mastercard': 'Mastercard',
  'jcb': 'JCB',
};

const invoiceTermLabels = <int, String>{14: '14 hari', 30: '30 hari'};

String? sensitiveHint(String value) {
  final digits = digitsOnly(value);
  if (digits.length < 4) return null;
  return digits.substring(digits.length - 4);
}

String digitsOnly(String value) => value.replaceAll(RegExp(r'\D'), '');

class CompanyDraft {
  const CompanyDraft({
    required this.legalName,
    required this.entityType,
    required this.npwp,
    required this.nib,
    required this.address,
    required this.city,
    required this.province,
    required this.postalCode,
    required this.companyPhone,
    required this.billingEmail,
    required this.contactName,
    required this.contactTitle,
    required this.contactPhone,
  });

  final String legalName;
  final String entityType;
  final String npwp;
  final String nib;
  final String address;
  final String city;
  final String province;
  final String postalCode;
  final String companyPhone;
  final String billingEmail;
  final String contactName;
  final String contactTitle;
  final String contactPhone;
}

class PaymentDraft {
  const PaymentDraft.bank({
    required String bankName,
    required String accountHolder,
    required String accountNumber,
  }) : this._(
         method: 'bank_transfer',
         bankName: bankName,
         accountHolder: accountHolder,
         accountNumber: accountNumber,
       );

  const PaymentDraft.card({
    required String cardBrand,
    required String cardLastFour,
    required String cardholderName,
  }) : this._(
         method: 'card',
         cardBrand: cardBrand,
         cardLastFour: cardLastFour,
         cardholderName: cardholderName,
       );

  const PaymentDraft.invoice({required int? invoiceTermDays})
    : this._(method: 'invoice', invoiceTermDays: invoiceTermDays);

  const PaymentDraft._({
    required this.method,
    this.bankName,
    this.accountHolder,
    this.accountNumber,
    this.cardBrand,
    this.cardLastFour,
    this.cardholderName,
    this.invoiceTermDays,
  });

  final String method;
  final String? bankName;
  final String? accountHolder;
  final String? accountNumber;
  final String? cardBrand;
  final String? cardLastFour;
  final String? cardholderName;
  final int? invoiceTermDays;
}

/// The first problem in the company form, or null when the draft can be stored.
String? companyDraftError(CompanyDraft draft) {
  if (draft.legalName.trim().isEmpty) return 'Isi nama badan usaha.';
  if (!companyEntityTypes.containsKey(draft.entityType)) {
    return 'Pilih bentuk badan usaha.';
  }
  final npwp = digitsOnly(draft.npwp);
  if (npwp.isNotEmpty && (npwp.length < 15 || npwp.length > 16)) {
    return 'NPWP harus 15 atau 16 digit.';
  }
  final nib = digitsOnly(draft.nib);
  if (nib.isNotEmpty && nib.length != 13) return 'NIB harus 13 digit.';
  if (draft.address.trim().length < 8) return 'Isi alamat perusahaan.';
  if (draft.city.trim().isEmpty) return 'Isi kota atau kabupaten.';
  if (draft.province.trim().isEmpty) return 'Isi provinsi.';
  if (digitsOnly(draft.postalCode).length != 5) {
    return 'Kode pos harus 5 digit.';
  }
  if (digitsOnly(draft.companyPhone).length < 8) {
    return 'Isi telepon perusahaan.';
  }
  if (!_emailOk(draft.billingEmail)) return 'Isi email penagihan yang valid.';
  if (draft.contactName.trim().isEmpty) return 'Isi nama penanggung jawab.';
  if (draft.contactTitle.trim().isEmpty) {
    return 'Isi jabatan penanggung jawab.';
  }
  if (digitsOnly(draft.contactPhone).length < 8) {
    return 'Isi telepon penanggung jawab.';
  }
  return null;
}

CompanyDraft normalizeCompany(CompanyDraft draft) {
  return CompanyDraft(
    legalName: draft.legalName.trim(),
    entityType: draft.entityType,
    npwp: digitsOnly(draft.npwp),
    nib: digitsOnly(draft.nib),
    address: draft.address.trim(),
    city: draft.city.trim(),
    province: draft.province.trim(),
    postalCode: digitsOnly(draft.postalCode),
    companyPhone: digitsOnly(draft.companyPhone),
    billingEmail: draft.billingEmail.trim(),
    contactName: draft.contactName.trim(),
    contactTitle: draft.contactTitle.trim(),
    contactPhone: digitsOnly(draft.contactPhone),
  );
}

/// The first problem in the payment form, or null when the draft can be stored.
String? paymentDraftError(PaymentDraft draft) {
  return switch (draft.method) {
    'bank_transfer' => _bankError(draft),
    'card' => _cardError(draft),
    'invoice' =>
      invoiceTermLabels.containsKey(draft.invoiceTermDays)
          ? null
          : 'Pilih jangka waktu tagihan.',
    _ => 'Pilih metode pembayaran.',
  };
}

PaymentDraft normalizePayment(PaymentDraft draft) {
  return switch (draft.method) {
    'card' => PaymentDraft.card(
      cardBrand: draft.cardBrand ?? '',
      cardLastFour: digitsOnly(draft.cardLastFour ?? ''),
      cardholderName: (draft.cardholderName ?? '').trim(),
    ),
    'invoice' => PaymentDraft.invoice(invoiceTermDays: draft.invoiceTermDays),
    _ => PaymentDraft.bank(
      bankName: (draft.bankName ?? '').trim(),
      accountHolder: (draft.accountHolder ?? '').trim(),
      accountNumber: digitsOnly(draft.accountNumber ?? ''),
    ),
  };
}

String? _bankError(PaymentDraft draft) {
  if ((draft.bankName ?? '').trim().isEmpty) return 'Isi nama bank.';
  if ((draft.accountHolder ?? '').trim().isEmpty) {
    return 'Isi nama pemilik rekening.';
  }
  final number = digitsOnly(draft.accountNumber ?? '');
  if (number.length < 6 || number.length > 20) {
    return 'Nomor rekening harus 6 sampai 20 digit.';
  }
  return null;
}

String? _cardError(PaymentDraft draft) {
  if (!cardBrandLabels.containsKey(draft.cardBrand)) {
    return 'Pilih merek kartu.';
  }
  if ((draft.cardholderName ?? '').trim().isEmpty) {
    return 'Isi nama pada kartu.';
  }
  if (digitsOnly(draft.cardLastFour ?? '').length != 4) {
    return 'Isi 4 digit terakhir kartu.';
  }
  return null;
}

bool _emailOk(String value) {
  final email = value.trim();
  final at = email.indexOf('@');
  if (at <= 0 || at != email.lastIndexOf('@')) return false;
  final domain = email.substring(at + 1);
  return domain.contains('.') &&
      !domain.startsWith('.') &&
      !domain.endsWith('.') &&
      !domain.contains(' ');
}

/// Portal account role. Floor employees use a different role set.
const portalAccountRoles = <String, String>{
  'owner': 'Pemilik',
  'admin': 'Admin perusahaan',
  'billing': 'Keuangan',
};

/// True when the portal role may manage employees and company profile.
bool portalCanManageCompany(String role) =>
    role == 'owner' || role == 'admin';

/// True when the portal role may edit payment / plan billing details.
bool portalCanManageBilling(String role) =>
    role == 'owner' || role == 'billing';

class AccountRecord {
  const AccountRecord({
    required this.id,
    required this.email,
    this.role = 'owner',
    this.displayName,
    this.avatarUrl,
    this.emailCodeSentAt,
    this.emailVerifiedAt,
    this.legalName,
    this.entityType,
    this.npwpHint,
    this.nibHint,
    this.address,
    this.city,
    this.province,
    this.postalCode,
    this.companyPhoneHint,
    this.billingEmail,
    this.contactName,
    this.contactTitle,
    this.contactPhoneHint,
    this.paymentMethod,
    this.bankName,
    this.accountHolder,
    this.accountNumberHint,
    this.cardBrand,
    this.cardLastFour,
    this.cardholderName,
    this.invoiceTermDays,
  });

  final String id;
  final String email;
  final String role;
  final String? displayName;
  final String? avatarUrl;
  final DateTime? emailCodeSentAt;
  final DateTime? emailVerifiedAt;
  final String? legalName;
  final String? entityType;
  final String? npwpHint;
  final String? nibHint;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;
  final String? companyPhoneHint;
  final String? billingEmail;
  final String? contactName;
  final String? contactTitle;
  final String? contactPhoneHint;
  final String? paymentMethod;
  final String? bankName;
  final String? accountHolder;
  final String? accountNumberHint;
  final String? cardBrand;
  final String? cardLastFour;
  final String? cardholderName;
  final int? invoiceTermDays;

  bool get emailVerified => emailVerifiedAt != null;

  bool get companyComplete => legalName != null && legalName!.trim().isNotEmpty;

  bool get paymentComplete =>
      paymentMethod != null && paymentMethod!.isNotEmpty;

  String get profileLabel {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return email;
  }

  String get roleLabel => portalAccountRoles[role] ?? role;

  factory AccountRecord.fromRow(Map<String, dynamic> row) {
    final role = row['role'] as String?;
    return AccountRecord(
      id: row['id'] as String,
      email: row['email'] as String,
      role: role != null && portalAccountRoles.containsKey(role)
          ? role
          : 'owner',
      displayName: row['display_name'] as String?,
      avatarUrl: row['avatar_url'] as String?,
      emailCodeSentAt: _time(row['email_code_sent_at']),
      emailVerifiedAt: _time(row['email_verified_at']),
      legalName: row['legal_name'] as String?,
      entityType: row['entity_type'] as String?,
      npwpHint: _hint(row['npwp_hint']),
      nibHint: _hint(row['nib_hint']),
      address: row['address'] as String?,
      city: row['city'] as String?,
      province: row['province'] as String?,
      postalCode: row['postal_code'] as String?,
      companyPhoneHint: _hint(row['company_phone_hint']),
      billingEmail: row['billing_email'] as String?,
      contactName: row['contact_name'] as String?,
      contactTitle: row['contact_title'] as String?,
      contactPhoneHint: _hint(row['contact_phone_hint']),
      paymentMethod: row['payment_method'] as String?,
      bankName: row['bank_name'] as String?,
      accountHolder: row['account_holder'] as String?,
      accountNumberHint: _hint(row['account_number_hint']),
      cardBrand: row['card_brand'] as String?,
      cardLastFour: row['card_last_four'] as String?,
      cardholderName: row['cardholder_name'] as String?,
      invoiceTermDays: row['invoice_term_days'] as int?,
    );
  }

  AccountRecord withCodeSent(DateTime at) {
    return _copy(emailCodeSentAt: at);
  }

  AccountRecord withEmailVerified(DateTime at) {
    return _copy(emailVerifiedAt: at);
  }

  AccountRecord withCompany(CompanyDraft company) {
    return _copy(
      legalName: company.legalName,
      entityType: company.entityType,
      npwpHint: company.npwp.isEmpty ? null : sensitiveHint(company.npwp),
      nibHint: company.nib.isEmpty ? null : sensitiveHint(company.nib),
      address: company.address,
      city: company.city,
      province: company.province,
      postalCode: company.postalCode,
      companyPhoneHint: sensitiveHint(company.companyPhone),
      billingEmail: company.billingEmail,
      contactName: company.contactName,
      contactTitle: company.contactTitle,
      contactPhoneHint: sensitiveHint(company.contactPhone),
    );
  }

  AccountRecord withPayment(PaymentDraft payment) {
    return _copy(
      paymentMethod: payment.method,
      bankName: payment.bankName,
      accountHolder: payment.accountHolder,
      accountNumberHint: sensitiveHint(payment.accountNumber ?? ''),
      cardBrand: payment.cardBrand,
      cardLastFour: payment.cardLastFour,
      cardholderName: payment.cardholderName,
      invoiceTermDays: payment.invoiceTermDays,
      replacePayment: true,
    );
  }

  AccountRecord _copy({
    DateTime? emailCodeSentAt,
    DateTime? emailVerifiedAt,
    String? legalName,
    String? entityType,
    String? npwpHint,
    String? nibHint,
    String? address,
    String? city,
    String? province,
    String? postalCode,
    String? companyPhoneHint,
    String? billingEmail,
    String? contactName,
    String? contactTitle,
    String? contactPhoneHint,
    String? paymentMethod,
    String? bankName,
    String? accountHolder,
    String? accountNumberHint,
    String? cardBrand,
    String? cardLastFour,
    String? cardholderName,
    int? invoiceTermDays,
    bool replacePayment = false,
  }) {
    return AccountRecord(
      id: id,
      email: email,
      role: role,
      displayName: displayName,
      avatarUrl: avatarUrl,
      emailCodeSentAt: emailCodeSentAt ?? this.emailCodeSentAt,
      emailVerifiedAt: emailVerifiedAt ?? this.emailVerifiedAt,
      legalName: legalName ?? this.legalName,
      entityType: entityType ?? this.entityType,
      npwpHint: npwpHint ?? this.npwpHint,
      nibHint: nibHint ?? this.nibHint,
      address: address ?? this.address,
      city: city ?? this.city,
      province: province ?? this.province,
      postalCode: postalCode ?? this.postalCode,
      companyPhoneHint: companyPhoneHint ?? this.companyPhoneHint,
      billingEmail: billingEmail ?? this.billingEmail,
      contactName: contactName ?? this.contactName,
      contactTitle: contactTitle ?? this.contactTitle,
      contactPhoneHint: contactPhoneHint ?? this.contactPhoneHint,
      paymentMethod: replacePayment ? paymentMethod : this.paymentMethod,
      bankName: replacePayment ? bankName : this.bankName,
      accountHolder: replacePayment ? accountHolder : this.accountHolder,
      accountNumberHint: replacePayment
          ? accountNumberHint
          : this.accountNumberHint,
      cardBrand: replacePayment ? cardBrand : this.cardBrand,
      cardLastFour: replacePayment ? cardLastFour : this.cardLastFour,
      cardholderName: replacePayment ? cardholderName : this.cardholderName,
      invoiceTermDays: replacePayment ? invoiceTermDays : this.invoiceTermDays,
    );
  }
}

DateTime? _time(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

String? _hint(Object? value) {
  if (value is! String || !RegExp(r'^[0-9]{4}$').hasMatch(value)) return null;
  return value;
}
