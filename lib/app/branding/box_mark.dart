import 'package:flutter/material.dart';

/// App mark used on the launch animation and sign-in screen.
class BoxMark extends StatelessWidget {
  const BoxMark({
    this.opacity = 1,
    this.margin = 0.08,
    this.background,
    this.atmosphere = true,
    super.key,
  });

  final double opacity;
  final double margin;
  final Color? background;
  final bool atmosphere;

  static const assetPath = 'assets/branding/box_mark.png';

  @override
  Widget build(BuildContext context) {
    final fade = opacity.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final inset = side.isFinite ? side * margin.clamp(0.0, 0.45) : 0.0;
        Widget mark = Padding(
          padding: EdgeInsets.all(inset),
          child: Opacity(
            opacity: fade,
            child: const Image(
              image: AssetImage(assetPath),
              fit: BoxFit.contain,
            ),
          ),
        );
        if (background != null) {
          mark = DecoratedBox(
            decoration: BoxDecoration(
              color: atmosphere ? null : background,
              gradient: atmosphere
                  ? const RadialGradient(
                      center: Alignment(0, -0.08),
                      radius: 1.15,
                      colors: [
                        Color(0xFF2A3148),
                        Color(0xFF181E30),
                        Color(0xFF0E121C),
                        Color(0xFF070910),
                      ],
                      stops: [0, 0.38, 0.72, 1],
                    )
                  : null,
            ),
            child: mark,
          );
        }
        return mark;
      },
    );
  }
}
