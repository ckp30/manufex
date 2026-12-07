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
        if (portal.restoringSession) {
          return const _PortalRestoreMask();
        }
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

class _PortalRestoreMask extends StatefulWidget {
  const _PortalRestoreMask();

  @override
  State<_PortalRestoreMask> createState() => _PortalRestoreMaskState();
}

class _PortalRestoreMaskState extends State<_PortalRestoreMask>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MeshBackground(
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final slide = (_controller.value * 2) - 1;
              return ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) {
                  return LinearGradient(
                    begin: Alignment(-1.0 + slide, -0.2),
                    end: Alignment(slide, 0.2),
                    colors: const [
                      Color(0xFF1D4ED8),
                      Color(0xFF1ABC9C),
                      Color(0xFFD7F5EE),
                      Color(0xFF1ABC9C),
                      Color(0xFF1D4ED8),
                    ],
                    stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
                  ).createShader(bounds);
                },
                child: child,
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/branding/box_mark.png',
                  width: 72,
                  height: 72,
                ),
                const SizedBox(height: 18),
                const Text(
                  'MANUFEX',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Memuat data…',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
