import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/supabase/tenant_local_guard.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late int wipeCount;
  late TenantLocalGuard guard;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    wipeCount = 0;
    guard = TenantLocalGuard(
      wipeCache: () async {
        wipeCount += 1;
      },
      preferences: prefs,
    );
  });

  test('first bind remembers the account without wiping', () async {
    final wiped = await guard.bindAccount('account-a');
    expect(wiped, isFalse);
    expect(wipeCount, 0);
    expect(guard.lastAccountId, 'account-a');
    expect(
      prefs.getString(AppConstants.lastSubscriptionAccountIdKey),
      'account-a',
    );
  });

  test('switching tenants wipes on-device cache', () async {
    await guard.bindAccount('account-a');
    final wiped = await guard.bindAccount('account-b');
    expect(wiped, isTrue);
    expect(wipeCount, 1);
    expect(guard.lastAccountId, 'account-b');
  });

  test('same tenant bind does not wipe again', () async {
    await guard.bindAccount('account-a');
    final wiped = await guard.bindAccount('account-a');
    expect(wiped, isFalse);
    expect(wipeCount, 0);
  });

  test('logout clearBoundAccount wipes and forgets tenant', () async {
    await guard.bindAccount('account-a');
    await guard.clearBoundAccount();
    expect(wipeCount, 1);
    expect(guard.lastAccountId, isNull);
  });
}
