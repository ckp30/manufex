import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/features/settings/presentation/pages/settings_page.dart';

void main() {
  testWidgets('settings groups keep tile ink on their own material', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const SettingsPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
