import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';

/// Shown while a persisted auth session is being restored.
///
/// Uses a ShaderMask shimmer so users don't see a login-page flash on relaunch.
class SessionLoadingPage extends StatefulWidget {
  const SessionLoadingPage({super.key});

  @override
  State<SessionLoadingPage> createState() => _SessionLoadingPageState();
}

class _SessionLoadingPageState extends State<SessionLoadingPage>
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
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final slide = (_controller.value * 2) - 1;
            return ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment(-1.0 + slide, -0.3),
                  end: Alignment(slide + 0.2, 0.3),
                  colors: const [
                    Color(0xFF334155),
                    Color(0xFF64748B),
                    Color(0xFFCBD5E1),
                    Color(0xFF64748B),
                    Color(0xFF334155),
                  ],
                  stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
                ).createShader(bounds);
              },
              child: const _DashboardSkeleton(),
            );
          },
        ),
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _Block(width: 42, height: 42, radius: 14),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Block(width: 140, height: 14),
                    SizedBox(height: 8),
                    _Block(width: 96, height: 10),
                  ],
                ),
              ),
              _Block(width: 36, height: 36, radius: 12),
            ],
          ),
          const SizedBox(height: 28),
          const _Block(width: 180, height: 20),
          const SizedBox(height: 10),
          const _Block(width: 240, height: 12),
          const SizedBox(height: 24),
          Row(
            children: const [
              Expanded(child: _Block(height: 96, radius: 18)),
              SizedBox(width: 12),
              Expanded(child: _Block(height: 96, radius: 18)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: const [
              Expanded(child: _Block(height: 96, radius: 18)),
              SizedBox(width: 12),
              Expanded(child: _Block(height: 96, radius: 18)),
            ],
          ),
          const SizedBox(height: 24),
          const _Block(width: 120, height: 14),
          const SizedBox(height: 12),
          const _Block(height: 72, radius: 16),
          const SizedBox(height: 10),
          const _Block(height: 72, radius: 16),
          const SizedBox(height: 10),
          const _Block(height: 72, radius: 16),
          const SizedBox(height: 24),
          const Center(child: _Block(width: 160, height: 10)),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({this.width, required this.height, this.radius = 10});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
