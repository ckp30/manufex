import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_language.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/auth/presentation/pages/mobile_only_page.dart';

class ManufexApp extends StatelessWidget {
  const ManufexApp({
    this.isWeb = kIsWeb,
    this.platform,
    super.key,
  });

  final bool isWeb;
  final TargetPlatform? platform;

  @override
  Widget build(BuildContext context) {
    if (!isMobilePhonePlatform(isWeb: isWeb, platform: platform)) {
      final indonesian = sl.isRegistered<AppLanguage>()
          ? sl<AppLanguage>().indonesian
          : true;
      return MobileOnlyApp(indonesian: indonesian);
    }
    final language = sl<AppLanguage>();
    return BlocProvider.value(
      value: sl<AuthBloc>(),
      child: ListenableBuilder(
        listenable: language,
        builder: (context, _) {
          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            locale: language.locale,
            supportedLocales: AppStrings.supportedLocales,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              return AppStringsHost(
                strings: AppStrings(language.indonesian),
                child: child ?? const SizedBox.shrink(),
              );
            },
            routerConfig: sl<GoRouter>(),
          );
        },
      ),
    );
  }
}
