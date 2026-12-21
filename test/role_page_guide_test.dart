import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/widgets/role_page_guide.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';

void main() {
  testWidgets('guide activates and scrolls to an offscreen target', (
    tester,
  ) async {
    final targetKey = GlobalKey();
    final scrollController = ScrollController();
    var activations = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: RolePageGuide(
                  role: UserRole.admin,
                  route: AppRoutes.catalog,
                  steps: [
                    CoachmarkStep(
                      title: 'Target',
                      body: 'Fokus ke item yang belum terlihat.',
                      key: targetKey,
                      onActivate: () async => activations++,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    children: [
                      const SizedBox(height: 1600),
                      KeyedSubtree(
                        key: targetKey,
                        child: const ListTile(title: Text('Guide target')),
                      ),
                      const SizedBox(height: 600),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(scrollController.offset, 0);
    await tester.tap(find.text('Panduan'));
    // The pulse ticker repeats forever, so pump explicit frames instead of
    // waiting for pumpAndSettle.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(activations, 1);
    expect(scrollController.offset, greaterThan(0));
    expect(find.text('1 dari 1'), findsOneWidget);
    expect(find.text('Lanjut'), findsNothing);
    expect(find.text('Selesai'), findsOneWidget);

    // Tombol Selesai di step terakhir harus menutup tour.
    await tester.tap(find.text('Selesai'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Selesai'), findsNothing);
  });

  testWidgets('guide scrolls to a keyed target on a later step', (
    tester,
  ) async {
    final firstKey = GlobalKey();
    final secondKey = GlobalKey();
    final controller = ScrollController();

    await tester.binding.setSurfaceSize(const Size(400, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              RolePageGuide(
                role: UserRole.operator,
                route: AppRoutes.production,
                steps: [
                  CoachmarkStep(
                    title: 'WO',
                    body: 'Pilih work order.',
                    key: firstKey,
                  ),
                  CoachmarkStep(
                    title: 'Progres',
                    body: 'Target di bawah viewport.',
                    key: secondKey,
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  children: [
                    KeyedSubtree(
                      key: firstKey,
                      child: const SizedBox(height: 80, child: Text('WO')),
                    ),
                    const SizedBox(height: 900),
                    KeyedSubtree(
                      key: secondKey,
                      child: const SizedBox(height: 80, child: Text('Progres')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Panduan'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(controller.offset, 0);

    await tester.tap(find.text('Lanjut'));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(controller.offset, greaterThan(400));
    expect(find.text('2 dari 2'), findsOneWidget);

    // Drain pending tooltip timer before test teardown.
    await tester.pump(const Duration(milliseconds: 300));
  });
}
