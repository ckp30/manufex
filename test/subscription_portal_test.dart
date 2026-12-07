import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/billing/domain/billing_cycle.dart';
import 'package:manufex/features/billing/domain/pricing_plan.dart';
import 'package:manufex/features/billing/domain/standard_plans.dart';
import 'package:manufex/features/billing/domain/subscription_entitlement.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/subscription/account_profile.dart';
import 'package:manufex/subscription/data/subscription_api.dart';
import 'package:manufex/subscription/main.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:manufex/subscription/portal_messages.dart';
import 'package:manufex/subscription/portal_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('the portal asks for Google before an account exists', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: PortalPage(portal: null)));
    expect(find.textContaining('SUPABASE_URL'), findsOneWidget);

    final portal = PortalController(_Gateway());
    await tester.pumpWidget(MaterialApp(home: PortalPage(portal: portal)));
    expect(find.textContaining('Satu kendali untuk produksi'), findsOneWidget);
    expect(find.text('Starter'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.text('Kirim tautan masuk'), findsNothing);
    expect(find.byTooltip('Profil'), findsNothing);
  });

  testWidgets('an active plan opens employee registration within the cap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final portal = PortalController(_Gateway());
    portal.stage = PortalStage.choosePlan;
    await tester.pumpWidget(MaterialApp(home: PortalPage(portal: portal)));
    expect(find.text('Starter'), findsOneWidget);
    expect(find.text('Hingga 5 karyawan'), findsOneWidget);

    portal
      ..accountId = 'account-1'
      ..planId = 'starter'
      ..stage = PortalStage.studio
      ..section = StudioSection.employees
      ..employees = [_employee('1')];
    portal.setCycle(portal.cycle);
    await tester.pump();
    expect(find.text('1 dari 5 karyawan'), findsOneWidget);
    expect(find.text('Nomor induk karyawan'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nomor induk karyawan'),
      'NIK-9',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Nama'), 'Sari');
    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      'sari@pabrik.test',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nomor telepon'),
      '08123456789',
    );
    await tester.tap(find.text('Daftarkan karyawan'));
    await tester.pumpAndSettle();
    expect(find.text('Sari · NIK-9'), findsOneWidget);
    expect(find.text('2 dari 5 karyawan'), findsOneWidget);

    portal.employees = [for (var i = 0; i < 5; i++) _employee('$i')];
    portal.setCycle(portal.cycle);
    await tester.pump();
    expect(
      find.text('Batas karyawan pada paket ini sudah tercapai.'),
      findsOneWidget,
    );
    expect(find.text('Nomor induk karyawan'), findsNothing);
  });

  testWidgets('a Google session asks for the email code before a plan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final gateway = _Gateway(
      user: const User(
        id: 'user-1',
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        email: 'ada@pabrik.test',
        createdAt: '2026-01-01T00:00:00Z',
      ),
      account: AccountRecord(
        id: 'account-1',
        email: 'ada@pabrik.test',
        displayName: 'Ada Pabrik',
      ),
    );
    final portal = PortalController(gateway);
    await portal.restore();
    await tester.pumpWidget(MaterialApp(home: PortalPage(portal: portal)));

    expect(find.text('Masuk dengan Google'), findsNothing);
    expect(find.text('Ada Pabrik'), findsOneWidget);
    expect(find.byTooltip('Ada Pabrik'), findsOneWidget);
    expect(find.text('Masukkan kode verifikasi'), findsOneWidget);
    expect(gateway.codeSends, 1);

    await tester.enterText(
      find.widgetWithText(TextField, 'Kode verifikasi'),
      '123456',
    );
    await tester.tap(find.text('Verifikasi kode'));
    await tester.pumpAndSettle();
    expect(find.text('Aktifkan paket untuk tim Anda.'), findsOneWidget);
    expect(find.text('Lengkapi informasi akun'), findsNothing);
  });

  test('a plan button asks for the account form until it is saved', () async {
    final gateway = _Gateway(
      user: const User(
        id: 'user-1',
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        email: 'ada@pabrik.test',
        createdAt: '2026-01-01T00:00:00Z',
      ),
    );
    final portal = PortalController(gateway);
    await portal.restore();
    expect(portal.stage, PortalStage.verifyEmail);

    await portal.verifyEmailCode('12');
    expect(portal.stage, PortalStage.verifyEmail);
    expect(portal.error, 'Masukkan kode dari email.');

    await portal.verifyEmailCode('123456');
    expect(portal.stage, PortalStage.choosePlan);

    final starter = standardPlans(indonesian: true).first;
    await portal.choosePlan(starter);
    expect(portal.stage, PortalStage.companyProfile);
    expect(portal.planId, isNull);

    final saved = await portal.saveCompany(
      const CompanyDraft(
        legalName: '',
        entityType: 'pt',
        npwp: '1',
        nib: '1',
        address: 'pendek',
        city: '',
        province: '',
        postalCode: '1',
        companyPhone: '1',
        billingEmail: 'bukan-email',
        contactName: '',
        contactTitle: '',
        contactPhone: '',
      ),
    );
    expect(saved, isFalse);
    expect(portal.stage, PortalStage.companyProfile);

    expect(await portal.saveCompany(_company()), isTrue);
    expect(portal.stage, PortalStage.paymentMethod);

    expect(
      await portal.savePayment(
        const PaymentDraft.invoice(invoiceTermDays: null),
      ),
      isFalse,
    );
    expect(
      await portal.savePayment(const PaymentDraft.invoice(invoiceTermDays: 30)),
      isTrue,
    );
    expect(portal.stage, PortalStage.studio);
    expect(portal.section, StudioSection.dashboard);
    expect(portal.planId, 'starter');

    portal.stage = PortalStage.choosePlan;
    await portal.choosePlan(starter);
    expect(portal.stage, PortalStage.studio);
    expect(portal.section, StudioSection.dashboard);
  });

  testWidgets('the payment step shows bank details by default', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final portal = PortalController(_Gateway())
      ..stage = PortalStage.paymentMethod
      ..account = const AccountRecord(
        id: 'account-1',
        email: 'ada@pabrik.test',
        displayName: 'Ada Pabrik',
        legalName: 'PT Ada Produksi',
      );
    await tester.pumpWidget(MaterialApp(home: PortalPage(portal: portal)));
    expect(find.text('Informasi metode pembayaran'), findsOneWidget);
    expect(find.text('Nomor rekening'), findsOneWidget);
    expect(find.text('Simpan metode pembayaran'), findsOneWidget);
  });

  testWidgets('studio analytics nav opens the production analysis section', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final portal = PortalController(_Gateway())
      ..accountId = 'account-1'
      ..planId = 'starter'
      ..stage = PortalStage.studio
      ..section = StudioSection.dashboard
      ..account = const AccountRecord(
        id: 'account-1',
        email: 'ada@pabrik.test',
        displayName: 'Ada Pabrik',
      );
    await tester.pumpWidget(MaterialApp(home: PortalPage(portal: portal)));
    expect(find.text('Analisis'), findsWidgets);

    await tester.tap(find.text('Analisis').first);
    await tester.pumpAndSettle();
    expect(portal.section, StudioSection.analytics);
    expect(find.text('Tracking lantai'), findsOneWidget);
    expect(find.text('Asisten Insight'), findsOneWidget);
  });

  testWidgets('a rate limited employee email explains the quota', (
    tester,
  ) async {
    final portal = PortalController(_Gateway());
    portal
      ..error = 'over_email_send_rate_limit'
      ..stage = PortalStage.studio
      ..section = StudioSection.employees
      ..planId = 'starter'
      ..employees = [_employee('1')];
    await tester.pumpWidget(MaterialApp(home: PortalPage(portal: portal)));
    expect(find.textContaining('batas pengiriman'), findsOneWidget);
    expect(
      find.textContaining('download.manufex.app/Manufex_v1.0.0(1).apk'),
      findsOneWidget,
    );
  });

  testWidgets(
    'opening a floor app route on web shows the subscription portal with blocked notice',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const SubscriptionApp(api: null, blockedAppAccess: true),
      );
      await tester.pump();

      expect(find.text(webFloorAppBlockedMessage), findsOneWidget);
      expect(
        find.textContaining('Satu kendali untuk produksi'),
        findsOneWidget,
      );
    },
  );
}

EmployeeRecord _employee(String id) {
  return EmployeeRecord(
    id: id,
    employeeNumber: 'NIK-$id',
    name: 'Karyawan $id',
    role: 'operator',
    email: '$id@pabrik.test',
    phone: '08123456789',
    linkSent: true,
  );
}

class _Gateway implements SubscriptionGateway {
  _Gateway({this.user, AccountRecord? account})
    : account =
          account ??
          AccountRecord(
            id: 'account-1',
            email: user?.email ?? 'ada@pabrik.test',
          );

  @override
  User? user;

  AccountRecord account;
  var codeSends = 0;

  @override
  Future<void> activatePlan({
    required String accountId,
    required PricingPlan plan,
    required BillingCycle cycle,
  }) async {}

  @override
  Future<String?> activePlanId(String accountId) async => null;

  @override
  Future<SubscriptionEntitlement?> fetchEntitlement(String accountId) async =>
      null;

  @override
  Future<List<EmployeeRecord>> employees(String accountId) async => const [];

  @override
  Future<AccountRecord> ensureAccount() async => account;

  @override
  Future<void> markEmailVerified(String accountId) async {
    account = account.withEmailVerified(DateTime.utc(2026, 1, 3));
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
    last = EmployeeRegistration(
      employee: EmployeeRecord(
        id: 'new',
        employeeNumber: employeeNumber,
        name: name,
        role: role,
        email: email,
        phone: phone,
        linkSent: true,
      ),
      emailSent: true,
    );
    return last!;
  }

  EmployeeRegistration? last;

  @override
  Future<void> saveCompany({
    required String accountId,
    required CompanyDraft company,
  }) async {
    account = account.withCompany(company);
  }

  @override
  Future<void> savePayment({
    required String accountId,
    required PaymentDraft payment,
  }) async {
    account = account.withPayment(payment);
  }

  @override
  Future<void> sendEmailCode(String accountId) async {
    codeSends += 1;
    account = account.withCodeSent(DateTime.utc(2026, 1, 2));
  }

  @override
  Future<String?> sendAppLink({
    required String employeeId,
    required String email,
  }) async => null;

  @override
  Future<void> setEmployeePassword(String password) async {}

  @override
  Future<void> claimEmployeeAuth(String employeeId) async {}

  @override
  Future<ProductionTrackingSnapshot> fetchProductionTracking(
    String accountId,
  ) async {
    return ProductionTrackingSnapshot(
      generatedAt: DateTime.utc(2026, 1, 1),
      activeWorkOrders: 0,
      closedWorkOrders: 0,
      dailyOrderCount: 0,
      dailyTargetQuantity: 0,
      dailyProducedQuantity: 0,
      openBoxes: 0,
      inTransitBoxes: 0,
      completedBoxes: 0,
      rejectUnits: 0,
      repairWaiting: 0,
      repairing: 0,
      repairDone: 0,
      warehouseReceivedUnits: 0,
      orders: const [],
      recentBoxes: const [],
    );
  }

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> verifyEmailCode({
    required String accountId,
    required String code,
  }) async {
    await markEmailVerified(accountId);
  }
}

CompanyDraft _company() {
  return const CompanyDraft(
    legalName: 'PT Ada Produksi',
    entityType: 'pt',
    npwp: '01.234.567.8-901.000',
    nib: '1234 5678 90123',
    address: 'Jl. Industri No. 8',
    city: 'Semarang',
    province: 'Jawa Tengah',
    postalCode: '50123',
    companyPhone: '024-1234567',
    billingEmail: 'billing@pabrik.test',
    contactName: 'Ada Pabrik',
    contactTitle: 'Direktur',
    contactPhone: '08123456789',
  );
}
