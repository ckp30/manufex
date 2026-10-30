import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/core/storage/local_cache_info.dart';
import 'package:manufex/features/legal/domain/legal_copy.dart';

void main() {
  test('privacy and terms stay reachable for every role and for guests', () {
    const guest = AuthUnauthenticated();
    expect(
      redirectForAuth(authState: guest, location: AppRoutes.privacy),
      isNull,
    );
    expect(
      redirectForAuth(authState: guest, location: AppRoutes.terms),
      isNull,
    );
    expect(
      redirectForAuth(authState: guest, location: AppRoutes.production),
      AppRoutes.login,
    );
    expect(
      redirectForAuth(authState: guest, location: AppRoutes.settings),
      AppRoutes.login,
    );

    for (final role in UserRole.values) {
      final authed = AuthAuthenticated(
        User(id: '1', name: 'A', username: 'a', role: role),
      );
      expect(
        redirectForAuth(authState: authed, location: AppRoutes.privacy),
        isNull,
      );
      expect(
        redirectForAuth(authState: authed, location: AppRoutes.terms),
        isNull,
      );
      expect(
        redirectForAuth(authState: authed, location: AppRoutes.settings),
        isNull,
      );
      expect(
        redirectForAuth(authState: authed, location: AppRoutes.settingsStorage),
        isNull,
      );
    }
  });

  test('cache size labels stay short', () {
    expect(formatByteSize(0), '0 B');
    expect(formatByteSize(1536), '1.5 KB');
    expect(formatByteSize(2 * 1024 * 1024), '2.0 MB');
  });

  test('notice text carries the same version the sign-in gate stores', () {
    for (final language in LegalLanguage.values) {
      final privacy = legalDocument(LegalDocumentKind.privacy, language);
      final terms = legalDocument(LegalDocumentKind.terms, language);
      final privacyText = privacy.sections
          .expand((section) => section.paragraphs)
          .join('\n');
      final termsText = terms.sections
          .expand((section) => section.paragraphs)
          .join('\n');
      expect(privacy.title, isNotEmpty);
      expect(terms.sections, isNotEmpty);
      expect(privacyText, contains(AppConstants.privacyNoticeVersion));
      expect(termsText, contains('Google Play Protect'));
    }
  });
}
