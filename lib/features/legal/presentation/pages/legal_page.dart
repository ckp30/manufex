import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_language.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/features/legal/domain/legal_copy.dart';

class LegalPage extends StatefulWidget {
  const LegalPage({required this.kind, super.key});

  final LegalDocumentKind kind;

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppStrings.of(context);
    final language = sl<AppLanguage>().indonesian
        ? LegalLanguage.indonesian
        : LegalLanguage.english;
    final document = legalDocument(widget.kind, language);
    return Scaffold(
      appBar: AppBar(
        title: Text(document.title),
        leading: IconButton(
          tooltip: text.back,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
              return;
            }
            context.go(AppRoutes.login);
          },
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [
                SegmentedButton<LegalLanguage>(
                  segments: const [
                    ButtonSegment(
                      value: LegalLanguage.indonesian,
                      label: Text('Indonesia'),
                    ),
                    ButtonSegment(
                      value: LegalLanguage.english,
                      label: Text('English'),
                    ),
                  ],
                  selected: {language},
                  onSelectionChanged: (selection) {
                    final next = selection.first == LegalLanguage.english
                        ? 'en'
                        : 'id';
                    sl<AppLanguage>().setCode(next);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  '${text.versionLabel} ${AppConstants.privacyNoticeVersion}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                for (final section in document.sections) ...[
                  const SizedBox(height: 20),
                  Text(
                    section.heading,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  for (final paragraph in section.paragraphs) ...[
                    const SizedBox(height: 8),
                    Text(paragraph, style: theme.textTheme.bodyMedium),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
