import 'package:flutter/material.dart';

/// AppColors defines the Zinc/Slate color palette tokens matching shadcn/ui aesthetic.
/// Section 10 of PRD.
class AppColors {
  AppColors._();

  // --- LIGHT THEME TOKENS ---
  static const Color lightBackground = Color(0xFFFAFAFA);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE4E4E7);
  static const Color lightPrimary = Color(0xFF18181B); // Original classic dark zinc
  static const Color lightOnPrimary = Color(0xFFFAFAFA); // White text
  static const Color lightSecondary = Color(0xFFF4F4F5);
  static const Color lightOnSecondary = Color(0xFF18181B);
  static const Color lightTextPrimary = Color(0xFF09090B);
  static const Color lightTextMuted = Color(0xFF71717A);

  // --- DARK THEME TOKENS ---
  static const Color darkBackground = Color(0xFF09090B);
  static const Color darkCard = Color(0xFF18181B);
  static const Color darkBorder = Color(0xFF27272A);
  static const Color darkPrimary = Color(0xFFFAFAFA);
  static const Color darkOnPrimary = Color(0xFF09090B);
  static const Color darkSecondary = Color(0xFF27272A);
  static const Color darkOnSecondary = Color(0xFFFAFAFA);
  static const Color darkTextPrimary = Color(0xFFFAFAFA);
  static const Color darkTextMuted = Color(0xFFA1A1AA);

  // --- SPANISH POS BRAND TOKENS (From reference system photo) ---
  static const Color brandYellow = Color(0xFFF6CA38); // Spanish POS yellow ticket background
  static const Color brandYellowBorder = Color(0xFFD97706);
  static const Color brandYellowLight = Color(0xFFFEF9C3); // Soft 30% light yellow
  static const Color brandYellowTicket = Color(0xFFFEF9C3); // 30% light ticket background
  static const Color posCategoryPeach = Color(0xFFFFEDD5); // Warm peach/cream category tile
  static const Color posCategoryPeachBorder = Color(0xFFFDBA74);
  static const Color posTotalBarDark = Color(0xFF0F172A); // Dark total bar strip

  // --- COMMON TOKENS ---
  static const Color destructive = Color(0xFFEF4444);
  static const Color destructiveHover = Color(0xFFDC2626);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);
}
