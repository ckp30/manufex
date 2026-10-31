import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/mesh_background.dart';
import 'package:manufex/subscription/onboarding_forms.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:manufex/subscription/portal_messages.dart';
import 'package:manufex/subscription/product_home.dart';
import 'package:manufex/subscription/studio/studio_plan_page.dart';
import 'package:manufex/subscription/studio/studio_shell.dart';

class PortalPage extends StatelessWidget {
  const PortalPage({
    required this.portal,
    this.blockedAppAccess = false,
    super.key,
  });

  final PortalController? portal;
  final bool blockedAppAccess;

  @override
  Widget build(BuildContext context) {
    final portal = this.portal;
    if (portal == null) {
      return ProductHome(
        notice: 'Portal ini membutuhkan SUPABASE_URL dan SUPABASE_ANON_KEY.',
        blockedAppAccess: blockedAppAccess,
      );
    }
    return ListenableBuilder(
      listenable: portal,
      builder: (context, _) {
        return switch (portal.stage) {
          PortalStage.signedOut => ProductHome(
            portal: portal,
            blockedAppAccess: blockedAppAccess,
          ),
          PortalStage.studio => StudioShell(
            portal: portal,
            blockedAppAccess: blockedAppAccess,
          ),
          _ => _Workspace(
            portal: portal,
            blockedAppAccess: blockedAppAccess,
          ),
        };
      },
    );
  }
}

class _Workspace extends StatelessWidget {
  const _Workspace({
    required this.portal,
    this.blockedAppAccess = false,
  });

  final PortalController portal;
  final bool blockedAppAccess;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              PortalBrandBar(
                actions: [
                  if (portal.signedIn) ...[
                    ProfileIcon(account: portal.account),
                    const SizedBox(width: 4),
                  ],
                  TextButton(
                    onPressed: portal.busy ? null : portal.signOut,
                    child: const Text('Keluar'),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1080),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (blockedAppAccess) ...[
                              const WebAppBlockedBanner(),
                              const SizedBox(height: 20),
                            ],
                            if (portal.account != null) ...[
                              AccountIdentity(account: portal.account!),
                              const SizedBox(height: 20),
                            ],
                            if (portal.error != null) ...[
                              Text(
                                _stageError(portal.stage, portal.error!),
                                style: const TextStyle(color: AppColors.rose),
                              ),
                              const SizedBox(height: 16),
                            ],
                            switch (portal.stage) {
                              PortalStage.verifyEmail => EmailCodeForm(
                                portal: portal,
                              ),
                              PortalStage.companyProfile => CompanyProfileForm(
                                portal: portal,
                              ),
                              PortalStage.paymentMethod => PaymentMethodForm(
                                portal: portal,
                              ),
                              PortalStage.choosePlan => PortalPlanPicker(
                                portal: portal,
                              ),
                              PortalStage.setPassword => EmployeePasswordForm(
                                portal: portal,
                              ),
                              PortalStage.signedOut ||
                              PortalStage.studio => const SizedBox.shrink(),
                            },
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _stageError(PortalStage stage, String error) {
  if (stage == PortalStage.verifyEmail) return verificationErrorText(error);
  return portalErrorText(error);
}
