import 'package:flutter/material.dart';

/// AppRadiiShadows provides standard border radii and subtle shadow constants.
/// Section 10 of PRD.
class AppRadiiShadows {
  AppRadiiShadows._();

  static const double radiusSm = 6.0;
  static const double radiusMd = 8.0; // Standard for cards, inputs, buttons
  static const double radiusLg = 12.0; // Standard for modals & dialogs
  static const double radiusFull = 999.0; // Capsule buttons / pill badges

  static final BorderRadius borderRadiusSm = BorderRadius.circular(radiusSm);
  static final BorderRadius borderRadiusMd = BorderRadius.circular(radiusMd);
  static final BorderRadius borderRadiusLg = BorderRadius.circular(radiusLg);
  static final BorderRadius borderRadiusFull = BorderRadius.circular(radiusFull);

  // Minimal flat shadows (2-5% opacity spreads)
  static const List<BoxShadow> subtleShadowLight = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.04),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> subtleShadowDark = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.25),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];
}
