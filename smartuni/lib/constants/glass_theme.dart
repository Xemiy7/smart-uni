import 'dart:ui';

import 'package:flutter/material.dart';

/// Shared glassmorphism palette for SmartUni.
abstract final class GlassTheme {
  static const Color glowCyan = Color(0xFF26C6FF);
  static const Color glowBlue = Color(0xFF0F75C0);
  static const Color glowPurple = Color(0xFF7C4DFF);
  static const Color accentLime = Color(0xFFB8F539);

  static List<BoxShadow> glowShadows({double intensity = 1}) {
    return [
      BoxShadow(
        color: glowCyan.withValues(alpha: 0.35 * intensity),
        blurRadius: 28,
        spreadRadius: -4,
        offset: const Offset(-6, 10),
      ),
      BoxShadow(
        color: glowPurple.withValues(alpha: 0.22 * intensity),
        blurRadius: 32,
        spreadRadius: -6,
        offset: const Offset(8, 14),
      ),
      BoxShadow(
        color: glowBlue.withValues(alpha: 0.18 * intensity),
        blurRadius: 20,
        spreadRadius: -2,
        offset: const Offset(0, 6),
      ),
    ];
  }
}
