import 'package:flutter/material.dart';

/// Theme-aware colors for screens that previously used hardcoded light values.
extension SmartUniTheme on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  Color get pageBackground => Theme.of(this).scaffoldBackgroundColor;

  Color get cardSurface => Theme.of(this).colorScheme.surface;

  Color get menuTileColor => isDarkMode
      ? const Color(0xFF2A2A2A)
      : const Color(0xFFDDE5EC);

  Color get statBoxColor => isDarkMode
      ? const Color(0xFF333333)
      : const Color(0xFFE8EDF2);

  Color get iconBoxColor =>
      isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;

  Color get primaryText => Theme.of(this).colorScheme.onSurface;

  Color get secondaryText => Theme.of(this).colorScheme.onSurfaceVariant;

  Color get profileBackdrop => isDarkMode
      ? const Color(0xFF0F1419)
      : const Color(0xFFB8D4E8);

  double get patternOpacity => isDarkMode ? 0.06 : 0.15;
}
