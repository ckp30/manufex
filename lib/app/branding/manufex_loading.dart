import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:manufex/app/branding/box_mark.dart';
import 'package:manufex/app/theme/app_colors.dart';

enum ManufexLoadingSize {
  /// Inline spinner for buttons and list footers.
  compact,

  /// Page / panel placeholder with mark + ring.
  medium,

  /// Full-bleed centered loader (splash-like).
  hero,
}

/// Branded Manufex loading motion: soft mark pulse + mint sweep ring.
class ManufexLoading extends StatefulWidget {
  const ManufexLoading({
    this.size = ManufexLoadingSize.medium,
    this.label,
    this.color = AppColors.mint,
    super.key,
  });

  final ManufexLoadingSize size;
  final String? label;
  final Color color;

  @override
  State<ManufexLoading> createState() => _ManufexLoadingState();
}

class _ManufexLoadingState extends State<ManufexLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dims = switch (widget.size) {
      ManufexLoadingSize.compact => (mark: 0.0, ring: 28.0, stroke: 2.4),
      ManufexLoadingSize.medium => (mark: 56.0, ring: 88.0, stroke: 2.8),
      ManufexLoadingSize.hero => (mark: 112.0, ring: 168.0, stroke: 3.2),
    };

    return AnimatedBuilder(
      animation: _motion,
      builder: (context, _) {
        final t = _motion.value;
        final pulse = 0.96 + (0.04 * math.sin(t * math.pi * 2));
        final sweep = Curves.easeInOut.transform(
          ((t * 2) % 1.0).clamp(0.0, 1.0),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: dims.ring,
              height: dims.ring,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size.square(dims.ring),
                    painter: _SweepRingPainter(
                      progress: t,
                      sweep: 0.22 + (0.18 * sweep),
                      color: widget.color,
                      stroke: dims.stroke,
                      trackOpacity: widget.size == ManufexLoadingSize.compact
                          ? 0.22
                          : 0.16,
                    ),
                  ),
                  if (dims.mark > 0)
                    Transform.scale(
                      scale: pulse,
                      child: SizedBox(
                        width: dims.mark,
                        height: dims.mark * 0.74,
                        child: const BoxMark(margin: 0, atmosphere: false),
                      ),
                    ),
                ],
              ),
            ),
            if (widget.label != null) ...[
              SizedBox(
                height: widget.size == ManufexLoadingSize.hero ? 22 : 14,
              ),
              Opacity(
                opacity: 0.55 + (0.45 * ((math.sin(t * math.pi * 2) + 1) / 2)),
                child: Text(
                  widget.label!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                    letterSpacing: widget.size == ManufexLoadingSize.hero
                        ? 2.4
                        : 0.6,
                    fontSize: widget.size == ManufexLoadingSize.hero ? 13 : 12,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Full-screen branded loading surface (portal / bootstrap overlays).
class ManufexLoadingScreen extends StatelessWidget {
  const ManufexLoadingScreen({
    this.label = 'Memuat Manufex…',
    this.background = true,
    super.key,
  });

  final String label;
  final bool background;

  @override
  Widget build(BuildContext context) {
    final body = Center(
      child: ManufexLoading(size: ManufexLoadingSize.hero, label: label),
    );
    if (!background) return body;
    return DecoratedBox(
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
      child: SizedBox.expand(child: body),
    );
  }
}

class _SweepRingPainter extends CustomPainter {
  const _SweepRingPainter({
    required this.progress,
    required this.sweep,
    required this.color,
    required this.stroke,
    required this.trackOpacity,
  });

  final double progress;
  final double sweep;
  final Color color;
  final double stroke;
  final double trackOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = color.withValues(alpha: trackOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [
          color.withValues(alpha: 0.05),
          color.withValues(alpha: 0.95),
          color.withValues(alpha: 0.05),
        ],
        stops: const [0.0, 0.55, 1.0],
        transform: GradientRotation(progress * math.pi * 2),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final start = progress * math.pi * 2;
    canvas.drawArc(rect, start, math.pi * 2 * sweep, false, arc);
  }

  @override
  bool shouldRepaint(covariant _SweepRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.sweep != sweep ||
        oldDelegate.color != color ||
        oldDelegate.stroke != stroke;
  }
}
