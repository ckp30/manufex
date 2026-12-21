import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/launch/launch_gate.dart';

void main() {
  testWidgets('launch gate builds the splash as the app root', (tester) async {
    final pending = Completer<void>();
    await tester.pumpWidget(LaunchGate(bootstrap: () => pending.future));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('MANUFEX'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1600));
  });

  testWidgets('launch gate survives a short screen', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pending = Completer<void>();
    await tester.pumpWidget(LaunchGate(bootstrap: () => pending.future));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1600));
  });

  testWidgets(
    'launch gate blocks web and desktop from starting the floor app',
    (tester) async {
      var bootstrapped = false;
      await tester.pumpWidget(
        LaunchGate(
          bootstrap: () async {
            bootstrapped = true;
          },
          isWeb: true,
        ),
      );
      await tester.pump();

      expect(bootstrapped, isFalse);
      expect(find.text('Hanya di perangkat ponsel'), findsOneWidget);
      expect(
        find.textContaining('Akses web dikhususkan untuk portal langganan'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        LaunchGate(
          bootstrap: () async {
            bootstrapped = true;
          },
          isWeb: false,
          platform: TargetPlatform.linux,
        ),
      );
      await tester.pump();

      expect(bootstrapped, isFalse);
      expect(find.text('Hanya di perangkat ponsel'), findsOneWidget);
    },
  );
}
