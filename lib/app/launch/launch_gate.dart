import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:manufex/app/app.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/locale/app_language.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/launch/launch_screen.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/auth/presentation/pages/mobile_only_page.dart';

class LaunchGate extends StatefulWidget {
  const LaunchGate({
    required this.bootstrap,
    this.isWeb = kIsWeb,
    this.platform,
    super.key,
  });

  final Future<void> Function() bootstrap;
  final bool isWeb;
  final TargetPlatform? platform;

  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate> {
  static const _hold = Duration(milliseconds: 360);
  static const _exit = LaunchScreen.exitDuration;

  var _exiting = false;
  var _showSplash = true;
  var _bootstrapped = false;
  var _introFinished = false;
  var _leaving = false;
  String? _errorMessage;

  bool get _allowed => isMobilePhonePlatform(
        isWeb: widget.isWeb,
        platform: widget.platform,
      );

  @override
  void initState() {
    super.initState();
    if (!_allowed) {
      return;
    }
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _open();
      }
    });
  }

  Future<void> _open() async {
    if (!_allowed) {
      return;
    }
    try {
      await widget.bootstrap();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      if (mounted) {
        setState(() {
          _errorMessage = sl.isRegistered<AppLanguage>()
              ? AppStrings(sl<AppLanguage>().indonesian).startupFailed
              : const AppStrings(true).startupFailed;
        });
      }
      return;
    }

    if (!mounted) {
      return;
    }
    _bootstrapped = true;
    _finishWhenReady();
  }

  void _onIntroComplete() {
    if (_introFinished) {
      return;
    }
    _introFinished = true;
    _finishWhenReady();
  }

  Future<void> _finishWhenReady() async {
    if (!mounted ||
        _leaving ||
        !_bootstrapped ||
        !_introFinished ||
        _errorMessage != null) {
      return;
    }
    _leaving = true;
    await Future<void>.delayed(_hold);
    if (!mounted) {
      return;
    }
    setState(() => _exiting = true);
    await Future<void>.delayed(_exit);
    if (mounted) {
      setState(() => _showSplash = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const MobileOnlyApp();
    }
    if (!_showSplash) {
      return ManufexApp(isWeb: widget.isWeb, platform: widget.platform);
    }
    return LaunchScreen(
      errorMessage: _errorMessage,
      exiting: _exiting,
      onIntroComplete: _onIntroComplete,
    );
  }
}
