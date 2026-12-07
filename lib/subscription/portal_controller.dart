import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:manufex/core/error/error_sanitizer.dart';
import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/pricing_plan.dart';
import 'package:manufex/features/billing/domain/standard_plans.dart';
import 'package:manufex/features/billing/domain/subscription_entitlement.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/subscription/account_profile.dart';
import 'package:manufex/subscription/auth_callback.dart';
import 'package:manufex/subscription/data/subscription_api.dart';
import 'package:manufex/subscription/employee_limit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum PortalStage {
  signedOut,
  verifyEmail,
  companyProfile,
  paymentMethod,
  choosePlan,
  studio,
  setPassword,
}

/// Signed-in Studio destinations after a plan is active.
enum StudioSection {
  dashboard,
  analytics,
  employees,
  plan,
  company,
  payment,
  downloads,
}

class PortalController extends ChangeNotifier {
  PortalController(this._api);

  final SubscriptionGateway _api;

  PortalStage stage = PortalStage.signedOut;
  StudioSection section = StudioSection.dashboard;
  BillingCycle cycle = BillingCycle.monthly;
  var busy = false;
  var restoringSession = false;
  String? error;
  String? accountId;
  AccountRecord? account;
  String? planId;
  SubscriptionEntitlement? entitlement;
  List<EmployeeRecord> employees = const [];
  ProductionTrackingSnapshot? productionTracking;
  var productionTrackingBusy = false;
  String? productionTrackingError;
  var _emailLinkConfirmed = false;
  var _passwordSetup = false;
  var passwordReady = false;
  Future<void>? _codeSend;
  PricingPlan? _pendingPlan;

  PricingPlan? get plan {
    final id = planId;
    if (id == null) return null;
    for (final plan in standardPlans(indonesian: true)) {
      if (plan.id == id) return plan;
    }
    return null;
  }

  bool get signedIn => _api.user != null;

  bool get canRegister {
    final current = plan;
    if (current == null) return false;
    if (!canManageCompany) return false;
    return employeeSlotOpen(
      registered: employees.length,
      limit: current.maxEmployees,
    );
  }

  String get portalRole => account?.role ?? 'owner';

  bool get canManageCompany => portalCanManageCompany(portalRole);

  bool get canManageBilling => portalCanManageBilling(portalRole);

  /// Employee seats used vs plan cap (`null` cap = unlimited).
  String get employeeQuotaLabel {
    final cap = plan?.maxEmployees;
    if (cap == null) return '${employees.length} karyawan (tanpa batas)';
    return '${employees.length} / $cap kursi karyawan';
  }

  int get pendingInvites =>
      employees.where((employee) => !employee.linkSent).length;

  void openStudio(StudioSection next) {
    if (stage != PortalStage.studio) return;
    if (!_sectionAllowed(next)) return;
    if (section == next) return;
    section = next;
    error = null;
    notifyListeners();
    if (next == StudioSection.analytics) {
      unawaited(loadProductionTracking());
    }
  }

  bool _sectionAllowed(StudioSection next) {
    return switch (next) {
      StudioSection.employees || StudioSection.company => canManageCompany,
      StudioSection.payment || StudioSection.plan => canManageBilling,
      _ => true,
    };
  }

  Future<void> loadProductionTracking({bool force = false}) async {
    final id = accountId;
    if (id == null || stage != PortalStage.studio) return;
    if (productionTrackingBusy) return;
    if (!force && productionTracking != null) return;
    productionTrackingBusy = true;
    productionTrackingError = null;
    notifyListeners();
    try {
      productionTracking = await _api.fetchProductionTracking(id);
    } catch (error) {
      productionTrackingError = _failure(error);
    } finally {
      productionTrackingBusy = false;
      notifyListeners();
    }
  }

  void showError(Object error) {
    this.error = sanitizeUserFacingError(error);
    busy = false;
    notifyListeners();
  }

  void beginSessionRestore() {
    if (restoringSession) return;
    restoringSession = true;
    notifyListeners();
  }

  void acceptEmailLink() {
    _emailLinkConfirmed = true;
  }

  void beginPasswordSetup() {
    _passwordSetup = true;
    passwordReady = false;
    stage = PortalStage.setPassword;
    error = null;
    notifyListeners();
  }

  Future<void> restore({bool fromSignOut = false}) async {
    try {
      if (_api.user == null) {
        if (!fromSignOut && stage != PortalStage.signedOut) return;
        stage = PortalStage.signedOut;
        section = StudioSection.dashboard;
        accountId = null;
        account = null;
        planId = null;
        entitlement = null;
        employees = const [];
        productionTracking = null;
        productionTrackingError = null;
        productionTrackingBusy = false;
        _passwordSetup = false;
        passwordReady = false;
        notifyListeners();
        return;
      }
      if (_passwordSetup || isEmployeeAuthUser(_api.user)) {
        _passwordSetup = true;
        stage = PortalStage.setPassword;
        busy = false;
        notifyListeners();
        return;
      }
      busy = true;
      error = null;
      notifyListeners();
      try {
        account = await _api.ensureAccount();
        accountId = account!.id;
        final current = account!;
        if (!current.emailVerified) {
          if (_emailLinkConfirmed) {
            await _api.markEmailVerified(current.id);
            account = current.withEmailVerified(DateTime.now().toUtc());
          } else {
            stage = PortalStage.verifyEmail;
            notifyListeners();
            if (current.emailCodeSentAt == null) await _dispatchCode();
            return;
          }
        }
        await _openWorkspace();
      } catch (error) {
        this.error = _failure(error);
      } finally {
        busy = false;
        notifyListeners();
      }
    } finally {
      if (restoringSession) {
        restoringSession = false;
        notifyListeners();
      }
    }
  }

  Future<void> setEmployeePassword(String password) async {
    final value = password.trim();
    if (value.length < 8) {
      error = 'Kata sandi minimal 8 karakter.';
      notifyListeners();
      return;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _api.setEmployeePassword(value);
      final employeeId = _employeeIdFromUser(_api.user);
      if (employeeId != null) {
        try {
          await _api.claimEmployeeAuth(employeeId);
        } catch (error, stackTrace) {
          debugPrint('claim_employee_auth failed: $error\n$stackTrace');
        }
      }
      passwordReady = true;
      stage = PortalStage.setPassword;
    } catch (error) {
      this.error = _failure(error);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  String? _employeeIdFromUser(User? user) {
    final value = user?.userMetadata?['employee_id'];
    return value is String && value.isNotEmpty ? value : null;
  }

  Future<void> signInWithGoogle() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _api.signInWithGoogle();
    } catch (error) {
      this.error = _failure(error);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> verifyEmailCode(String code) async {
    final id = accountId;
    final current = account;
    if (id == null || current == null) return;
    final token = code.trim();
    if (token.length < 6) {
      error = 'Masukkan kode dari email.';
      notifyListeners();
      return;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _api.verifyEmailCode(accountId: id, code: token);
      account = current.withEmailVerified(DateTime.now().toUtc());
      await _openWorkspace();
    } catch (error) {
      this.error = _failure(error);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> resendEmailCode() async {
    _codeSend = null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _dispatchCode(force: true);
    } catch (error) {
      this.error = _failure(error);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> saveCompany(CompanyDraft draft) async {
    final problem = companyDraftError(draft);
    if (problem != null) {
      error = problem;
      notifyListeners();
      return false;
    }
    final id = accountId;
    final current = account;
    if (id == null || current == null) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final saved = normalizeCompany(draft);
      await _api.saveCompany(accountId: id, company: saved);
      account = current.withCompany(saved);
      final pending = _pendingPlan;
      if (pending != null && account!.paymentComplete) {
        await _commitPlan(pending);
        return true;
      }
      if (!account!.paymentComplete) {
        stage = PortalStage.paymentMethod;
        return true;
      }
      await _openWorkspace();
      return true;
    } catch (error) {
      this.error = _failure(error);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> savePayment(PaymentDraft draft) async {
    final problem = paymentDraftError(draft);
    if (problem != null) {
      error = problem;
      notifyListeners();
      return false;
    }
    final id = accountId;
    final current = account;
    if (id == null || current == null) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final saved = normalizePayment(draft);
      await _api.savePayment(accountId: id, payment: saved);
      account = current.withPayment(saved);
      final pending = _pendingPlan;
      if (pending != null) {
        await _commitPlan(pending);
        return true;
      }
      await _openWorkspace();
      return true;
    } catch (error) {
      this.error = _failure(error);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _openWorkspace() async {
    final current = account;
    final id = accountId;
    if (current == null || id == null) return;
    final fetched = await _api.fetchEntitlement(id);
    entitlement = fetched;
    if (fetched != null) {
      planId = fetched.hasAccess ? fetched.planId : null;
    } else {
      planId = await _api.activePlanId(id);
    }
    if (planId == null) {
      stage = PortalStage.choosePlan;
      employees = const [];
      return;
    }
    employees = await _api.employees(id);
    if (stage != PortalStage.studio) {
      section = StudioSection.dashboard;
    }
    stage = PortalStage.studio;
  }

  Future<void> _dispatchCode({bool force = false}) async {
    final id = accountId;
    final current = account;
    if (id == null || current == null) return;
    if (!force && current.emailCodeSentAt != null) return;
    if (!force && _codeSend != null) {
      await _codeSend;
      return;
    }
    final run = _api.sendEmailCode(id);
    _codeSend = run;
    try {
      await run;
      account = (account ?? current).withCodeSent(DateTime.now().toUtc());
    } catch (error) {
      _codeSend = null;
      rethrow;
    }
  }

  void setCycle(BillingCycle value) {
    cycle = value;
    notifyListeners();
  }

  Future<void> choosePlan(PricingPlan plan) async {
    if (accountId == null || plan.contactSales) return;
    final current = account;
    if (current != null && !current.companyComplete) {
      _pendingPlan = plan;
      stage = PortalStage.companyProfile;
      error = null;
      notifyListeners();
      return;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _commitPlan(plan);
    } catch (error) {
      this.error = _failure(error);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _commitPlan(PricingPlan plan) async {
    final id = accountId;
    if (id == null) return;
    await _api.activatePlan(accountId: id, plan: plan, cycle: cycle);
    planId = plan.id;
    _pendingPlan = null;
    employees = await _api.employees(id);
    section = StudioSection.dashboard;
    stage = PortalStage.studio;
  }

  Future<bool> registerEmployee({
    required String employeeNumber,
    required String name,
    required String role,
    required String email,
    required String phone,
  }) async {
    final account = accountId;
    if (account == null || !canRegister) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final result = await _api.registerEmployee(
        accountId: account,
        employeeNumber: employeeNumber.trim(),
        name: name.trim(),
        role: role,
        email: email.trim(),
        phone: phone.trim(),
      );
      employees = [...employees, result.employee];
      if (!result.emailSent) {
        error = result.emailError ?? 'email_failed';
      }
      return true;
    } catch (error) {
      this.error = _failure(error);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> resendAppLink(EmployeeRecord employee) async {
    if (employee.linkSent) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final emailError = await _api.sendAppLink(
        employeeId: employee.id,
        email: employee.email,
      );
      if (emailError != null) {
        error = emailError;
        return;
      }
      employees = [
        for (final current in employees)
          if (current.id == employee.id)
            EmployeeRecord(
              id: current.id,
              employeeNumber: current.employeeNumber,
              name: current.name,
              role: current.role,
              email: current.email,
              phone: current.phone,
              linkSent: true,
            )
          else
            current,
      ];
    } catch (error) {
      this.error = _failure(error);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _api.signOut();
    stage = PortalStage.signedOut;
    section = StudioSection.dashboard;
    accountId = null;
    account = null;
    planId = null;
    entitlement = null;
    employees = const [];
    productionTracking = null;
    productionTrackingError = null;
    productionTrackingBusy = false;
    _emailLinkConfirmed = false;
    _passwordSetup = false;
    passwordReady = false;
    _codeSend = null;
    _pendingPlan = null;
    notifyListeners();
  }

  String _failure(Object error) {
    return sanitizeUserFacingError(error);
  }
}
