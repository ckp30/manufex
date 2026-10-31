import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/subscription/account_profile.dart';

void main() {
  test('portal role gates for company vs billing', () {
    expect(portalCanManageCompany('owner'), isTrue);
    expect(portalCanManageBilling('owner'), isTrue);

    expect(portalCanManageCompany('admin'), isTrue);
    expect(portalCanManageBilling('admin'), isFalse);

    expect(portalCanManageCompany('billing'), isFalse);
    expect(portalCanManageBilling('billing'), isTrue);

    expect(portalAccountRoles.keys, containsAll(['owner', 'admin', 'billing']));
  });
}
