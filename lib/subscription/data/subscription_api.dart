import 'package:flutter/foundation.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_remote.dart';
import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/pricing_plan.dart';
import 'package:manufex/features/billing/domain/subscription_entitlement.dart';
import 'package:manufex/features/dashboard/data/production_tracking_remote.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/subscription/account_profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:manufex/core/error/error_sanitizer.dart';

const _accountColumns =
    'id, email, role, display_name, avatar_url, email_code_sent_at, email_verified_at, '
    'legal_name, entity_type, npwp_hint, nib_hint, address, city, province, '
    'postal_code, company_phone_hint, billing_email, contact_name, contact_title, '
    'contact_phone_hint, payment_method, bank_name, account_holder, '
    'account_number_hint, card_brand, card_last_four, cardholder_name, '
    'invoice_term_days';

/// APK download address included in the employee email.
const appDownloadUrl = String.fromEnvironment(
  'MANUFEX_APP_URL',
  defaultValue: 'https://download.manufex.app/Manufex_v1.0.0(1).apk',
);

/// Cloudflare portal used for invite / reset-password redirects.
const portalUrl = String.fromEnvironment(
  'MANUFEX_PORTAL_URL',
  defaultValue: 'https://manufex.app',
);

class EmployeeRecord {
  const EmployeeRecord({
    required this.id,
    required this.employeeNumber,
    required this.name,
    required this.role,
    required this.email,
    required this.phone,
    required this.linkSent,
  });

  final String id;
  final String employeeNumber;
  final String name;
  final String role;
  final String email;
  final String phone;
  final bool linkSent;

  factory EmployeeRecord.fromRow(Map<String, dynamic> row) {
    return EmployeeRecord(
      id: row['id'] as String,
      employeeNumber: row['employee_number'] as String,
      name: row['name'] as String,
      role: row['role'] as String,
      email: row['email'] as String,
      phone: row['phone'] as String,
      linkSent: row['app_link_sent_at'] != null,
    );
  }
}

class EmployeeRegistration {
  const EmployeeRegistration({
    required this.employee,
    required this.emailSent,
    this.emailError,
  });

  final EmployeeRecord employee;
  final bool emailSent;
  final String? emailError;
}

abstract class SubscriptionGateway {
  User? get user;

  Future<void> signInWithGoogle();

  Future<void> signOut();

  Future<AccountRecord> ensureAccount();

  Future<void> sendEmailCode(String accountId);

  Future<void> verifyEmailCode({
    required String accountId,
    required String code,
  });

  Future<void> markEmailVerified(String accountId);

  Future<void> saveCompany({
    required String accountId,
    required CompanyDraft company,
  });

  Future<void> savePayment({
    required String accountId,
    required PaymentDraft payment,
  });

  Future<String?> activePlanId(String accountId);

  /// Read-only entitlement check. Returns null when unavailable so callers can
  /// fail open with cached/previous state.
  Future<SubscriptionEntitlement?> fetchEntitlement(String accountId);

  Future<void> activatePlan({
    required String accountId,
    required PricingPlan plan,
    required BillingCycle cycle,
  });

  Future<List<EmployeeRecord>> employees(String accountId);

  Future<EmployeeRegistration> registerEmployee({
    required String accountId,
    required String employeeNumber,
    required String name,
    required String role,
    required String email,
    required String phone,
  });

  Future<String?> sendAppLink({
    required String employeeId,
    required String email,
  });

  Future<void> setEmployeePassword(String password);

  Future<void> claimEmployeeAuth(String employeeId);

  Future<ProductionTrackingSnapshot> fetchProductionTracking(String accountId);
}

class SubscriptionApi implements SubscriptionGateway {
  SubscriptionApi(this._client);

  final SupabaseClient _client;
  late final SubscriptionEntitlementRemote _entitlementRemote =
      SubscriptionEntitlementRemote(() => _client);

  @override
  User? get user => _client.auth.currentUser;

  @override
  Future<void> signInWithGoogle() {
    return _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: portalUrl,
      scopes: 'openid email profile',
    );
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<AccountRecord> ensureAccount() async {
    final current = user;
    final email = current?.email;
    if (current == null || email == null || email.isEmpty) {
      throw StateError('not_signed_in');
    }
    final name = googleProfileName(current.userMetadata);
    final avatar = googleProfileAvatar(current.userMetadata);
    final existing = await _client
        .from('subscription_accounts')
        .select(_accountColumns)
        .eq('auth_user_id', current.id)
        .maybeSingle();
    if (existing != null) {
      final row = AccountRecord.fromRow(existing);
      final nextName = name ?? row.displayName;
      final nextAvatar = avatar ?? row.avatarUrl;
      if (row.email == email &&
          row.displayName == nextName &&
          row.avatarUrl == nextAvatar) {
        return row;
      }
      final updated = await _client
          .from('subscription_accounts')
          .update({
            'email': email,
            'display_name': nextName,
            'avatar_url': nextAvatar,
          })
          .eq('id', row.id)
          .select(_accountColumns)
          .single();
      return AccountRecord.fromRow(updated);
    }
    final created = await _client
        .from('subscription_accounts')
        .insert({
          'auth_user_id': current.id,
          'email': email,
          'role': 'owner',
          'display_name': name,
          'avatar_url': avatar,
        })
        .select(_accountColumns)
        .single();
    return AccountRecord.fromRow(created);
  }

  @override
  Future<void> sendEmailCode(String accountId) async {
    final email = user?.email;
    if (email == null || email.isEmpty) throw StateError('not_signed_in');
    await _client.auth.signInWithOtp(email: email, shouldCreateUser: false);
    await _client
        .from('subscription_accounts')
        .update({
          'email_code_sent_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', accountId);
  }

  @override
  Future<void> verifyEmailCode({
    required String accountId,
    required String code,
  }) async {
    final email = user?.email;
    if (email == null || email.isEmpty) throw StateError('not_signed_in');
    await _client.auth.verifyOTP(
      email: email,
      token: code.trim(),
      type: OtpType.email,
    );
    await markEmailVerified(accountId);
  }

  @override
  Future<void> markEmailVerified(String accountId) {
    return _client
        .from('subscription_accounts')
        .update({'email_verified_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', accountId);
  }

  @override
  Future<void> saveCompany({
    required String accountId,
    required CompanyDraft company,
  }) {
    return _client
        .from('subscription_accounts')
        .update({
          'legal_name': company.legalName,
          'entity_type': company.entityType,
          'npwp': company.npwp.isEmpty ? null : company.npwp,
          'nib': company.nib.isEmpty ? null : company.nib,
          'address': company.address,
          'city': company.city,
          'province': company.province,
          'postal_code': company.postalCode,
          'company_phone': company.companyPhone,
          'billing_email': company.billingEmail,
          'contact_name': company.contactName,
          'contact_title': company.contactTitle,
          'contact_phone': company.contactPhone,
        })
        .eq('id', accountId);
  }

  @override
  Future<void> savePayment({
    required String accountId,
    required PaymentDraft payment,
  }) {
    return _client
        .from('subscription_accounts')
        .update({
          'payment_method': payment.method,
          'bank_name': payment.bankName,
          'account_holder': payment.accountHolder,
          'account_number': payment.accountNumber,
          'card_brand': payment.cardBrand,
          'card_last_four': payment.cardLastFour,
          'cardholder_name': payment.cardholderName,
          'invoice_term_days': payment.invoiceTermDays,
        })
        .eq('id', accountId);
  }

  @override
  Future<String?> activePlanId(String accountId) async {
    final entitlement = await fetchEntitlement(accountId);
    if (entitlement == null) {
      final row = await _client
          .from('subscriptions')
          .select('plan_id, status, period_end')
          .eq('account_id', accountId)
          .maybeSingle();
      if (row == null) return null;
      final mapped = SubscriptionEntitlement.fromRow(
        Map<String, dynamic>.from(row),
        accountId: accountId,
      );
      return mapped.hasActiveSubscription ? mapped.planId : null;
    }
    return entitlement.hasActiveSubscription ? entitlement.planId : null;
  }

  @override
  Future<SubscriptionEntitlement?> fetchEntitlement(String accountId) {
    return _entitlementRemote.fetchCurrent(accountId: accountId);
  }

  @override
  Future<void> activatePlan({
    required String accountId,
    required PricingPlan plan,
    required BillingCycle cycle,
  }) async {
    final start = DateTime.now().toUtc();
    final end = cycle == BillingCycle.yearly
        ? DateTime.utc(start.year + 1, start.month, start.day)
        : DateTime.utc(start.year, start.month + 1, start.day);
    await _client.from('subscriptions').upsert({
      'account_id': accountId,
      'plan_id': plan.id,
      'billing_cycle': cycle.wire,
      'status': 'active',
      'period_start': start.toIso8601String(),
      'period_end': end.toIso8601String(),
    }, onConflict: 'account_id');
  }

  @override
  Future<List<EmployeeRecord>> employees(String accountId) async {
    final rows = await _client
        .from('employees')
        .select(
          'id, employee_number, name, role, email, phone, app_link_sent_at',
        )
        .eq('subscription_account_id', accountId)
        .order('created_at');
    return [
      for (final row in rows)
        EmployeeRecord.fromRow(Map<String, dynamic>.from(row)),
    ];
  }

  @override
  Future<EmployeeRegistration> registerEmployee({
    required String accountId,
    required String employeeNumber,
    required String name,
    required String role,
    required String email,
    required String phone,
  }) async {
    final created = await _client
        .from('employees')
        .insert({
          'subscription_account_id': accountId,
          'employee_number': employeeNumber,
          'name': name,
          'role': role,
          'email': email,
          'phone': phone,
        })
        .select(
          'id, employee_number, name, role, email, phone, app_link_sent_at',
        )
        .single();
    final employee = EmployeeRecord.fromRow(Map<String, dynamic>.from(created));
    final emailError = await sendAppLink(
      employeeId: employee.id,
      email: employee.email,
    );
    final sent = emailError == null;
    return EmployeeRegistration(
      employee: sent
          ? EmployeeRecord(
              id: employee.id,
              employeeNumber: employee.employeeNumber,
              name: employee.name,
              role: employee.role,
              email: employee.email,
              phone: employee.phone,
              linkSent: true,
            )
          : employee,
      emailSent: sent,
      emailError: emailError,
    );
  }

  /// Sends one employee email: password-setup link, then the app download.
  @override
  Future<String?> sendAppLink({
    required String employeeId,
    required String email,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'send-app-link',
        body: {
          'employee_id': employeeId,
          'email': email,
          'redirect_to': portalUrl,
        },
      );
      if (response.status >= 200 && response.status < 300) return null;
      final failure = AppLinkFailure(response.status, response.data);
      if (appLinkFunctionMissing(failure)) return 'function_not_found';
      return appLinkErrorText(failure.details);
    } on AuthException catch (error, stackTrace) {
      debugPrint(
        'App link email failed: ${sanitizeErrorForLog(error)}\n$stackTrace',
      );
      return sanitizeUserFacingError(error);
    } catch (error, stackTrace) {
      debugPrint(
        'App link email failed: ${sanitizeErrorForLog(error)}\n$stackTrace',
      );
      return sanitizeUserFacingError(error);
    }
  }

  @override
  Future<void> setEmployeePassword(String password) {
    return _client.auth.updateUser(UserAttributes(password: password));
  }

  @override
  Future<void> claimEmployeeAuth(String employeeId) {
    return _client.rpc(
      'claim_employee_auth',
      params: {'p_employee_id': employeeId},
    );
  }

  @override
  Future<ProductionTrackingSnapshot> fetchProductionTracking(String accountId) {
    return ProductionTrackingRemote(() => _client).fetch(accountId);
  }
}

class AppLinkFailure {
  const AppLinkFailure(this.status, this.details);

  final int status;
  final Object? details;
}

bool appLinkFunctionMissing(AppLinkFailure failure) {
  if (failure.status == 404) return true;
  final details = failure.details;
  final text = details is Map
      ? '${details['code']} ${details['message']} ${details['error']}'
      : '$details';
  final normalized = text.toLowerCase();
  return normalized.contains('not_found') || normalized.contains('not found');
}

String appLinkErrorText(Object? details) {
  if (details is Map) {
    final error = details['error'] ?? details['message'] ?? details['code'];
    if (error != null && '$error'.isNotEmpty) {
      return sanitizeUserFacingError(
        Exception('$error'),
        fallback: 'email_failed',
      );
    }
  }
  if (details is String && details.isNotEmpty) {
    return sanitizeUserFacingError(
      Exception(details),
      fallback: 'email_failed',
    );
  }
  return 'email_failed';
}
