import 'dart:async';

import 'package:flutter/material.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/subscription/auth_callback.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:manufex/subscription/portal_page.dart';
import 'package:manufex/subscription/data/subscription_api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Web-only subscription portal. The floor app does not start this entry point.
Future<void> main() => runSubscriptionPortal();

Future<void> runSubscriptionPortal() async {
  WidgetsFlutterBinding.ensureInitialized();
  final blockedAppAccess = isFloorAppPath(Uri.base.path);
  SubscriptionApi? api;
  String? callbackError;
  var emailLinkConfirmed = false;
  var passwordSetup = false;
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
      // Implicit puts the session in the email redirect. PKCE would only
      // succeed in the same browser that requested the link.
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.implicit,
      ),
    );
    api = SubscriptionApi(Supabase.instance.client);
    AuthCallback? callback;
    try {
      callback = await completePortalSignIn(Supabase.instance.client.auth);
    } on AuthException catch (error) {
      callbackError = error.message;
    } catch (error) {
      callbackError = '$error';
    }
    passwordSetup =
        callback != null &&
        (isPasswordSetupCallback(callback) ||
            isEmployeeAuthUser(Supabase.instance.client.auth.currentUser));
    emailLinkConfirmed =
        !passwordSetup && callback != null && confirmsEmailInbox(callback);
  }
  runApp(
    SubscriptionApp(
      api: api,
      callbackError: callbackError,
      emailLinkConfirmed: emailLinkConfirmed,
      passwordSetup: passwordSetup,
      blockedAppAccess: blockedAppAccess,
    ),
  );
}

class SubscriptionApp extends StatefulWidget {
  const SubscriptionApp({
    required this.api,
    this.callbackError,
    this.emailLinkConfirmed = false,
    this.passwordSetup = false,
    this.blockedAppAccess = false,
    super.key,
  });

  final SubscriptionApi? api;
  final String? callbackError;
  final bool emailLinkConfirmed;
  final bool passwordSetup;
  final bool blockedAppAccess;

  @override
  State<SubscriptionApp> createState() => _SubscriptionAppState();
}

class _SubscriptionAppState extends State<SubscriptionApp> {
  PortalController? _portal;
  StreamSubscription<AuthState>? _auth;

  @override
  void initState() {
    super.initState();
    final api = widget.api;
    if (api == null) return;
    final portal = PortalController(api);
    _portal = portal;
    final callbackError = widget.callbackError;
    if (callbackError != null) portal.showError(callbackError);
    final hasSession = Supabase.instance.client.auth.currentSession != null;
    if (widget.passwordSetup) {
      portal.beginPasswordSetup();
    } else {
      if (widget.emailLinkConfirmed) {
        portal.acceptEmailLink();
      }
      if (hasSession) {
        portal.beginSessionRestore();
      }
    }
    _auth = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedOut) {
        portal.restore(fromSignOut: true);
        return;
      }
      if (state.session != null) portal.restore();
    }, onError: (Object error, StackTrace _) => portal.showError(error));
    if (!widget.passwordSetup) portal.restore();
  }

  @override
  void dispose() {
    _auth?.cancel();
    _portal?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Manufex',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      onGenerateRoute: (settings) {
        final routeName = settings.name ?? '/';
        final blocked = widget.blockedAppAccess || isFloorAppPath(routeName);
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => PortalPage(
            portal: _portal,
            blockedAppAccess: blocked,
          ),
        );
      },
    );
  }
}
