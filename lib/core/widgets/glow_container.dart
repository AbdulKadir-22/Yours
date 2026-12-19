import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// Reusable animated glow wrapper using layered [BoxShadow]s.
/// Respects reduced-motion settings via [MediaQuery.disableAnimationsOf].
class GlowContainer extends StatelessWidget {
  const GlowContainer({
    super.key,
    required this.child,
    this.color = AppColors.glowWhite,
    this.blurRadius = 24,
    this.spreadRadius = 2,
    this.opacity = 0.28,
    this.borderRadius = AppSpacing.pillRadius,
    this.enabled = true,
    this.duration = const Duration(milliseconds: 200),
  });

  final Widget child;
  final Color color;
  final double blurRadius;
  final double spreadRadius;
  final double opacity;
  final double borderRadius;
  final bool enabled;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final effectiveDuration = disableAnimations ? Duration.zero : duration;

    return AnimatedContainer(
      duration: effectiveDuration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: color.withValues(alpha: opacity),
                  blurRadius: blurRadius,
                  spreadRadius: spreadRadius,
                ),
                BoxShadow(
                  color: color.withValues(alpha: opacity * 0.5),
                  blurRadius: blurRadius * 1.6,
                  spreadRadius: spreadRadius * 1.5,
                ),
              ]
            : const [],
      ),
      child: child,
    );
  }
}

