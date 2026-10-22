import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/subscription/employee_limit.dart';

void main() {
  test('starter stops at five employees and enterprise does not', () {
    expect(employeeSlotOpen(registered: 4, limit: 5), isTrue);
    expect(employeeSlotOpen(registered: 5, limit: 5), isFalse);
    expect(employeeSlotOpen(registered: 100, limit: null), isTrue);
  });
}
