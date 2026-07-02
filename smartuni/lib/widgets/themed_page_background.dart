import 'package:flutter/material.dart';

import '../../utils/app_theme_extensions.dart';
import 'glass/glass_container.dart';

/// Background with soft gradient + pattern for glass UI pages.
class ThemedPageBackground extends StatelessWidget {
  final Widget child;

  const ThemedPageBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF0A0E14),
                  const Color(0xFF121A28),
                  const Color(0xFF0D1520),
                ]
              : [
                  const Color(0xFFEAF4FF),
                  const Color(0xFFF5FAFF),
                  const Color(0xFFE3F0FF),
                ],
        ),
        image: DecorationImage(
          image: const AssetImage('images/app background pattern 1.png'),
          fit: BoxFit.cover,
          opacity: context.patternOpacity,
        ),
      ),
      child: child,
    );
  }
}

/// Glass-styled surface for dashboard cards and panels.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      margin: margin,
      padding: padding,
      borderRadius: 22,
      showGlow: true,
      child: child,
    );
  }
}
