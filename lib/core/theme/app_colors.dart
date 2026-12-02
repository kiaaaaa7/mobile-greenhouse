import 'package:flutter/material.dart';

/// Palette roles come from desain_mobile.md. Text variants are darkened where
/// the original fill token would fall below 4.5:1 on its soft background.
abstract final class AppColors {
  static const leaf = Color(0xFF2F6B4F);
  static const leafLight = Color(0xFFEAF4EE);
  static const leafDark = Color(0xFF1F4A37);
  static const clay = Color(0xFFC97B3E);
  static const blueFill = Color(0xFF3E7FC9);

  static const success = Color(0xFF2F6B4F);
  static const successSoft = Color(0xFFEAF4EE);
  static const warning = Color(0xFF9A5F1C);
  static const warningFill = Color(0xFFB4762A);
  static const warningSoft = Color(0xFFFBF1E2);
  static const danger = Color(0xFFA53830);
  static const dangerFill = Color(0xFFB3433B);
  static const dangerSoft = Color(0xFFFBEBE9);
  static const info = Color(0xFF2F6BAF);
  static const infoSoft = Color(0xFFEAF2FB);

  static const page = Color(0xFFF6F4EE);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF243033);
  static const mute = Color(0xFF5F6A72);
  static const line = Color(0xFFE3E0D5);
  static const skeleton = Color(0xFFEFEBE1);
  static const cream = Color(0xFFF9F7F1);

  static const cardShadow = BoxShadow(
    color: Color(0x0A243033),
    blurRadius: 2,
    offset: Offset(0, 1),
  );
}
