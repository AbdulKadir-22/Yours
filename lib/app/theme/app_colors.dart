import 'package:flutter/material.dart';

/// Centralized dark-only color palette for the Journal app.
abstract final class AppColors {
  static const Color background = Color(0xFF000000);
  static const Color surface = Color(0xFF0D0D0D);
  static const Color surfaceRaised = Color(0xFF161616);
  static const Color border = Color(0xFF2A2A2A);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA1A1A1);
  static const Color textMuted = Color(0xFF6B6B6B);

  static const Color primaryButton = Color(0xFFFFFFFF);
  static const Color primaryButtonText = Color(0xFF000000);

  /// Accent color used strictly for toggles (e.g. App Lock switch).
  static const Color accent = Color(0xFF34C759);
  static const Color danger = Color(0xFFFF453A);

  // Task priority & glow tokens
  static const Color priorityLow = Color(0xFF6B6B6B);
  static const Color priorityMedium = Color(0xFF0A84FF);
  static const Color priorityHigh = Color(0xFFFF9F0A);
  static const Color priorityUrgent = Color(0xFFFF453A);
  static const Color glowWhite = Color(0xFFFFFFFF);
}

