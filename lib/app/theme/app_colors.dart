import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF070910);
  static const backgroundLift = Color(0xFF0E121C);
  static const surface = Color(0xFF151A27);
  static const surfaceHigh = Color(0xFF1D2436);
  static const border = Color(0xFF2A3348);
  static const mint = Color(0xFF6EF3C5);
  static const mintDim = Color(0xFF1A3D36);
  static const indigo = Color(0xFF7B8CFF);
  static const indigoDim = Color(0xFF22264A);
  static const amber = Color(0xFFFFC46B);
  static const rose = Color(0xFFFF6B8A);
  static const text = Color(0xFFF5F7FF);
  static const textMuted = Color(0xFF9AA3BB);
  static const textFaint = Color(0xFF6B7388);

  static const _productTones = <Color>[
    mint,
    indigo,
    amber,
    rose,
    Color(0xFF7DD3FC),
    Color(0xFFC4B5FD),
    Color(0xFFF9A8D4),
    Color(0xFF86EFAC),
  ];

  /// Stable color for a product name, so the same product always looks the same.
  static Color forProduct(String name) {
    final key = name.trim().toLowerCase();
    if (key.isEmpty) return textMuted;
    var hash = 0;
    for (final unit in key.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return _productTones[hash % _productTones.length];
  }
}
