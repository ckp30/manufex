import 'package:flutter/material.dart';
import 'package:manufex/app/branding/box_mark.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/core/constants/app_constants.dart';

class MobileOnlyApp extends StatelessWidget {
  const MobileOnlyApp({this.indonesian = true, super.key});

  final bool indonesian;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AppStringsHost(
        strings: AppStrings.fromBool(indonesian),
        child: const MobileOnlyPage(),
      ),
    );
  }
}

class MobileOnlyPage extends StatelessWidget {
  const MobileOnlyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 64,
                          height: 64,
                          child: BoxMark(margin: 0, atmosphere: false),
                        ),
                        const SizedBox(height: 16),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.mintDim,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(10),
                            child: Icon(
                              Icons.smartphone_rounded,
                              color: AppColors.mint,
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          text.mobileOnlyTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          text.mobileOnlyBody,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          text.webPortalAccessHint,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textFaint,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
