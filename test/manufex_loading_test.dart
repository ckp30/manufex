import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/branding/box_mark.dart';
import 'package:manufex/app/branding/manufex_loading.dart';

void main() {
  testWidgets('medium loading shows the box mark and label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: ManufexLoading(
              size: ManufexLoadingSize.medium,
              label: 'Memuat Manufex…',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BoxMark), findsOneWidget);
    expect(find.text('Memuat Manufex…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ManufexLoading), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('compact loading is ring-only without the mark', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: ManufexLoading(size: ManufexLoadingSize.compact),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(BoxMark), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
