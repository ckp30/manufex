import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:manufex/app/branding/box_mark.dart';
import 'package:manufex/app/branding/manufex_loading.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/core/constants/app_constants.dart';

class LaunchScreen extends StatefulWidget {
  const LaunchScreen({
    this.errorMessage,
    this.exiting = false,
    this.onIntroComplete,
    super.key,
  });

  static const introDuration = Duration(milliseconds: 3200);
  static const exitDuration = Duration(milliseconds: 520);

  final String? errorMessage;
  final bool exiting;
  final VoidCallback? onIntroComplete;

  @override
  State<LaunchScreen> createState() => _LaunchScreenState();
}

class _LaunchScreenState extends State<LaunchScreen>
    with TickerProviderStateMixin {
  /// Cold start runs Hive and network work on the UI isolate. One stalled
  /// frame would otherwise skip the whole intro, so each step is capped.
  static const _maxStep = Duration(milliseconds: 64);

  late final AnimationController _intro;
  late final Ticker _clock;
  var _applied = Duration.zero;
  Duration? _lastElapsed;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: LaunchScreen.introDuration,
    );
    _clock = createTicker(_onTick);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      precacheImage(const AssetImage(BoxMark.assetPath), context);
      _clock.start();
    });
  }

  void _onTick(Duration elapsed) {
    final previous = _lastElapsed ?? elapsed;
    _lastElapsed = elapsed;
    var step = elapsed - previous;
    if (step > _maxStep) {
      step = _maxStep;
    }
    if (step < Duration.zero) {
      step = Duration.zero;
    }
    _applied += step;
    final span = LaunchScreen.introDuration.inMicroseconds;
    final progress = _applied.inMicroseconds / span;
    if (progress >= 1) {
      _clock.stop();
      _intro.value = 1;
      widget.onIntroComplete?.call();
      return;
    }
    _intro.value = progress;
  }

  @override
  void dispose() {
    _clock.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AnimatedOpacity(
        opacity: widget.exiting ? 0 : 1,
        duration: LaunchScreen.exitDuration,
        curve: Curves.easeInOut,
        child: Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.12),
                radius: 1.15,
                colors: [
                  Color(0xFF2A3148),
                  Color(0xFF181E30),
                  Color(0xFF0E121C),
                  Color(0xFF070910),
                ],
                stops: [0, 0.38, 0.72, 1],
              ),
            ),
            child: SizedBox.expand(
              child: AnimatedBuilder(
                animation: _intro,
                builder: (context, _) {
                  return _LaunchCanvas(
                    intro: _intro.value,
                    errorMessage: widget.errorMessage,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LaunchCanvas extends StatelessWidget {
  const _LaunchCanvas({required this.intro, required this.errorMessage});

  final double intro;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    const duration = 3.2;
    final time = intro * duration;
    final nameOpacity = Curves.easeOut.transform(
      ((time - 1.15) / 0.75).clamp(0.0, 1.0),
    );
    final nameSettle = Curves.easeOut.transform(
      ((time - 1.15) / 1.05).clamp(0.0, 1.0),
    );
    final nameScale = 0.78 + (0.22 * nameSettle);
    final loaderOpacity = Curves.easeOut.transform(
      ((time - 1.85) / 0.55).clamp(0.0, 1.0),
    );

    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.center,
      children: [
        SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 5),
              Flexible(
                flex: 8,
                child: FittedBox(
                  child: SizedBox(
                    width: 320,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 200,
                          height: 148,
                          child: BoxMark(atmosphere: false),
                        ),
                        const SizedBox(height: 40),
                        Opacity(
                          opacity: nameOpacity,
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - nameSettle)),
                            child: Transform.scale(
                              scale: nameScale,
                              child: Text(
                                AppConstants.appName.toUpperCase(),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      color: const Color(0xFFF5F7FF),
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 10,
                                    ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Opacity(
                          opacity: errorMessage == null ? loaderOpacity : 0,
                          child: const ManufexLoading(
                            size: ManufexLoadingSize.compact,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(flex: 5),
              SizedBox(
                height: 36,
                child: errorMessage == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.rose),
                        ),
                      ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ],
    );
  }
}
