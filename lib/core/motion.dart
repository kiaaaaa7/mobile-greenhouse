import 'package:flutter/material.dart';

/// Motion is intentionally small: press feedback, state changes, and sheets.
/// Nothing loops, and reduced motion removes movement while keeping the change.
abstract final class AppMotion {
  static const press = Duration(milliseconds: 120);
  static const quick = Duration(milliseconds: 160);
  static const sheet = Duration(milliseconds: 250);
  static const value = Duration(milliseconds: 320);

  static const easeOut = Cubic(0.23, 1, 0.32, 1);
  static const easeInOut = Cubic(0.77, 0, 0.175, 1);
  static const sheetCurve = Cubic(0.2, 0, 0, 1);

  static bool reduced(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context);
  }

  static Duration duration(BuildContext context, Duration duration) {
    return reduced(context) ? const Duration(milliseconds: 1) : duration;
  }

  static double pressScale(BuildContext context) => reduced(context) ? 1 : 0.97;
}
