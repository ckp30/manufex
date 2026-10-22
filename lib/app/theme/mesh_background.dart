import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';

class MeshBackground extends StatelessWidget {
  const MeshBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.background,
                Color(0xFF101627),
                AppColors.background,
              ],
            ),
          ),
          child: SizedBox.expand(),
        ),
        Positioned(
          top: -80,
          right: -40,
          child: _Glow(
            color: AppColors.indigo.withValues(alpha: 0.28),
            size: 240,
          ),
        ),
        Positioned(
          top: 180,
          left: -90,
          child: _Glow(
            color: AppColors.mint.withValues(alpha: 0.16),
            size: 280,
          ),
        ),
        child,
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color, blurRadius: 90, spreadRadius: 40),
          ],
        ),
      ),
    );
  }
}
