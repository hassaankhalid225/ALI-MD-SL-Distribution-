import 'package:flutter/material.dart';

/// AppTypography defines typography scale using clean geometric sans-serif (Inter)
/// and monospace font family for currency & numeric values.
/// Section 10 of PRD.
class AppTypography {
  AppTypography._();

  static const String fontSans = 'Inter';
  static const String fontMono = 'monospace';

  static TextStyle display(Color color) => TextStyle(
        fontFamily: fontSans,
        fontSize: 30,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: -0.5,
      );

  static TextStyle heading(Color color) => TextStyle(
        fontFamily: fontSans,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: -0.2,
      );

  static TextStyle subheading(Color color) => TextStyle(
        fontFamily: fontSans,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static TextStyle body(Color color) => TextStyle(
        fontFamily: fontSans,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle caption(Color color) => TextStyle(
        fontFamily: fontSans,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle mono(Color color, {double fontSize = 14, FontWeight fontWeight = FontWeight.w500}) => TextStyle(
        fontFamily: fontMono,
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      );
}
