import 'package:flutter/material.dart';

/// The shop asked for no pop-ups at the bottom of the screen, in any
/// situation. Placed under MaterialApp, this takes the place of the usual
/// ScaffoldMessenger: every bar the program (or a package) asks to show is
/// removed again straight away, before it is ever drawn.
class NoSnackBarMessenger extends ScaffoldMessenger {
  const NoSnackBarMessenger({super.key, required super.child});

  @override
  ScaffoldMessengerState createState() => _NoSnackBarMessengerState();
}

class _NoSnackBarMessengerState extends ScaffoldMessengerState {
  @override
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnackBar(
    SnackBar snackBar, {
    AnimationStyle? snackBarAnimationStyle,
  }) {
    final controller = super.showSnackBar(snackBar, snackBarAnimationStyle: snackBarAnimationStyle);
    // Nothing else is ever waiting, so the bar just added is the current one
    removeCurrentSnackBar();
    return controller;
  }

  @override
  ScaffoldFeatureController<MaterialBanner, MaterialBannerClosedReason> showMaterialBanner(
    MaterialBanner materialBanner,
  ) {
    final controller = super.showMaterialBanner(materialBanner);
    removeCurrentMaterialBanner();
    return controller;
  }
}
