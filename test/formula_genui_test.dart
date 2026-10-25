import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/genui/formula_genui_panel.dart';
import 'package:manufex/features/bom/genui/gemini_config.dart';

void main() {
  test('gemini stays unconfigured until a key is provided', () {
    expect(GeminiConfig.model, 'gemini-3.5-flash-lite');
    expect(GeminiConfig.isConfigured, isFalse);
  });

  testWidgets('formula help explains how to set the model', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: FormulaGenUiPanel(directory: BomDirectory())),
      ),
    );
    await tester.pump();

    expect(find.text('Susun dengan bantuan'), findsOneWidget);
    expect(find.textContaining('gemini.env.json'), findsOneWidget);
  });
}
