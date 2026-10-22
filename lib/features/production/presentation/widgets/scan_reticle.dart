import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';

class ScanReticle extends StatefulWidget {
  const ScanReticle({super.key, this.lift = 0});

  /// Moves the frame up by this many logical pixels.
  final double lift;

  @override
  State<ScanReticle> createState() => _ScanReticleState();
}

class _ScanReticleState extends State<ScanReticle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _ReticlePainter(
            progress: _controller.value,
            lift: widget.lift,
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _ReticlePainter extends CustomPainter {
  _ReticlePainter({required this.progress, required this.lift});

  final double progress;
  final double lift;

  @override
  void paint(Canvas canvas, Size size) {
    const cut = 248.0;
    const cornerRadius = 28.0;
    const armLength = 16.0;

    final rect = Rect.fromCenter(
      center: size.center(Offset.zero) - Offset(0, lift),
      width: cut,
      height: cut,
    );
    final rrect = RRect.fromRectAndRadius(
      rect,
      const Radius.circular(cornerRadius),
    );

    final dim = Paint()..color = Colors.black.withValues(alpha: 0.55);
    final overlay = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(overlay, dim);

    final cornerPaint = Paint()
      ..color = AppColors.mint
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final cornerPath = Path();

    cornerPath
      ..moveTo(rect.left, rect.top + cornerRadius + armLength)
      ..lineTo(rect.left, rect.top + cornerRadius)
      ..arcTo(
        Rect.fromLTWH(rect.left, rect.top, cornerRadius * 2, cornerRadius * 2),
        math.pi,
        math.pi / 2,
        false,
      )
      ..lineTo(rect.left + cornerRadius + armLength, rect.top);

    cornerPath
      ..moveTo(rect.right - cornerRadius - armLength, rect.top)
      ..lineTo(rect.right - cornerRadius, rect.top)
      ..arcTo(
        Rect.fromLTWH(
          rect.right - cornerRadius * 2,
          rect.top,
          cornerRadius * 2,
          cornerRadius * 2,
        ),
        -math.pi / 2,
        math.pi / 2,
        false,
      )
      ..lineTo(rect.right, rect.top + cornerRadius + armLength);

    cornerPath
      ..moveTo(rect.right, rect.bottom - cornerRadius - armLength)
      ..lineTo(rect.right, rect.bottom - cornerRadius)
      ..arcTo(
        Rect.fromLTWH(
          rect.right - cornerRadius * 2,
          rect.bottom - cornerRadius * 2,
          cornerRadius * 2,
          cornerRadius * 2,
        ),
        0,
        math.pi / 2,
        false,
      )
      ..lineTo(rect.right - cornerRadius - armLength, rect.bottom);

    cornerPath
      ..moveTo(rect.left + cornerRadius + armLength, rect.bottom)
      ..lineTo(rect.left + cornerRadius, rect.bottom)
      ..arcTo(
        Rect.fromLTWH(
          rect.left,
          rect.bottom - cornerRadius * 2,
          cornerRadius * 2,
          cornerRadius * 2,
        ),
        math.pi / 2,
        math.pi / 2,
        false,
      )
      ..lineTo(rect.left, rect.bottom - cornerRadius - armLength);

    canvas.drawPath(cornerPath, cornerPaint);

    final y = rect.top + 16 + (rect.height - 32) * progress;
    final laser = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          AppColors.mint.withValues(alpha: 0),
          AppColors.mint,
          AppColors.mint.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(rect.left + 18, y, rect.width - 36, 2));
    canvas.drawLine(
      Offset(rect.left + 18, y),
      Offset(rect.right - 18, y),
      laser,
    );
  }

  @override
  bool shouldRepaint(covariant _ReticlePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.lift != lift;
  }
}
