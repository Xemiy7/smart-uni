import 'dart:ui';

import 'package:flutter/material.dart';

import '../../constants/glass_theme.dart';

Future<T?> showGlassDialog<T>({
  required BuildContext context,
  Widget? title,
  required Widget content,
  List<Widget>? actions,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: _GlassDialogBody(
        title: title,
        content: content,
        actions: actions,
      ),
    ),
  );
}

Future<T?> showGlassBottomSheet<T>({
  required BuildContext context,
  required Widget child,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(ctx).viewInsets.bottom,
      ),
      child: _GlassDialogBody(
        content: child,
        borderRadius: 28,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    ),
  );
}

class _GlassDialogBody extends StatelessWidget {
  final Widget? title;
  final Widget content;
  final List<Widget>? actions;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const _GlassDialogBody({
    this.title,
    required this.content,
    this.actions,
    this.borderRadius = 24,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark
        ? const Color(0xFF1A2332).withValues(alpha: 0.82)
        : const Color(0xFFF0F6FF).withValues(alpha: 0.78);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: GlassTheme.glowShadows(intensity: 1.1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.55),
                width: 1.4,
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  fill,
                  isDark
                      ? const Color(0xFF0F1724).withValues(alpha: 0.88)
                      : const Color(0xFFE8F4FF).withValues(alpha: 0.72),
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null) ...[
                  DefaultTextStyle(
                    style: Theme.of(context).textTheme.titleLarge!.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    child: title!,
                  ),
                  const SizedBox(height: 14),
                ],
                Flexible(
                  child: SingleChildScrollView(
                    child: DefaultTextStyle(
                      style: Theme.of(context).textTheme.bodyMedium!,
                      child: content,
                    ),
                  ),
                ),
                if (actions != null && actions!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: actions!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
