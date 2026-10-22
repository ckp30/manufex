import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/launch/launch_screen.dart';

void main() {
  testWidgets('launch screen reveals the Manufex wordmark under the box', (
    tester,
  ) async {
    await tester.pumpWidget(const LaunchScreen());
    await tester.pump();

    final word = find.text('MANUFEX');
    expect(word, findsOneWidget);
    expect(
      tester
          .widget<Opacity>(
            find.ancestor(of: word, matching: find.byType(Opacity)).first,
          )
          .opacity,
      0,
    );

    await _advance(tester, const Duration(milliseconds: 2000));
    expect(
      tester
          .widget<Opacity>(
            find.ancestor(of: word, matching: find.byType(Opacity)).first,
          )
          .opacity,
      greaterThan(0.9),
    );

    await tester.pump(const Duration(milliseconds: 1400));
    expect(find.textContaining('could not start'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('launch screen shows a startup failure', (tester) async {
    await tester.pumpWidget(
      const LaunchScreen(errorMessage: 'Manufex could not start.'),
    );

    expect(find.text('Manufex could not start.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

Future<void> _advance(WidgetTester tester, Duration duration) async {
  const step = Duration(milliseconds: 32);
  var elapsed = Duration.zero;
  while (elapsed < duration) {
    final remaining = duration - elapsed;
    final next = remaining < step ? remaining : step;
    await tester.pump(next);
    elapsed += next;
  }
}
