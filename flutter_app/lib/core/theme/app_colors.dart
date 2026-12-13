import 'package:flutter/material.dart';

/// Color tokens extracted directly from the DORSU SmartConnect UI reference.
/// Follows a 60-30-10 visual hierarchy:
/// - 60% Neutral Canvas (#F7F8FA / #FFFFFF)
/// - 30% Structural Surfaces & Warm Atmospheric Wash (#FDE5D6 / #F3F4F6)
/// - 10% High-Intent Brand & Semantic Accents (#FA6423 / #22C55E)
class AppColors {
  AppColors._();

  // Brand Primary Accent (Coral-Orange from reference active icons & tabs)
  static const Color primary = Color(0xFFFA6423);
  static const Color primaryLight = Color(0xFFFF834D);
  static const Color primaryDark = Color(0xFFE04D0F);
  static const Color primarySoft = Color(0xFFFFF1EA);

  // Warm Peach Atmospheric Header Gradient (Top wash in reference screens)
  static const Color peachWashTop = Color(0xFFFDE3D3);
  static const Color peachWashMid = Color(0xFFFEF0E7);

  // Neutral Surfaces & Canvas
  static const Color scaffoldBackground = Color(0xFFF7F8FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF3F4F6);
  static const Color surfaceInput = Color(0xFFFAF6F4);
  static const Color borderSubtle = Color(0xFFECEEF2);

  // Typography Ink Colors
  static const Color textPrimary = Color(0xFF14151A);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);

  // Semantic Status Colors (Always paired with labels/icons)
  static const Color success = Color(0xFF22C55E);
  static const Color successTrack = Color(0xFFC4F3D5);
  static const Color successSoft = Color(0xFFECFDF3);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFFFBEB);

  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSoft = Color(0xFFFEF2F2);

  static const Color info = Color(0xFF3B82F6);
  static const Color infoSoft = Color(0xFFEFF6FF);

  // Primary Gradient (used on active category icon tiles & primary CTAs)
  static const LinearGradient primaryTileGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF844B), Color(0xFFF45618)],
  );

  // Top Header Atmospheric Wash Gradient
  static const LinearGradient headerWashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFDE2D2),
      Color(0xFFFEF2EA),
      Color(0xFFF7F8FA),
    ],
    stops: [0.0, 0.55, 1.0],
  );
}
