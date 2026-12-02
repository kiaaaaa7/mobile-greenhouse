
import 'package:flutter/material.dart';

import 'app_colors.dart';

// ============================================================
// GREENTEA TYPOGRAPHY SYSTEM
// ============================================================

abstract final class AppType {
  // ----------------------------------------------------------
  // EDITORIAL SERIF
  // ----------------------------------------------------------

  static TextStyle fraunces(
      double size, {
        double weight = 600,
        Color color = AppColors.forest,
        double height = 1.08,
        double? letterSpacing,
        bool italic = false,
      }) {
    return TextStyle(
      fontFamily: 'Fraunces',
      fontSize: size,
      height: height,
      color: color,
      letterSpacing: letterSpacing,
      fontStyle: italic
          ? FontStyle.italic
          : FontStyle.normal,
      fontVariations: [
        FontVariation('wght', weight),
        FontVariation(
          'opsz',
          size.clamp(9.0, 144.0).toDouble(),
        ),
        const FontVariation('SOFT', 35),
        const FontVariation('WONK', 1),
      ],
    );
  }

  // ----------------------------------------------------------
  // SANS SERIF INTERFACE FONT
  // ----------------------------------------------------------

  static TextStyle inter(
      double size, {
        double weight = 450,
        Color color = AppColors.ink,
        double height = 1.42,
        double? letterSpacing,
        List<FontFeature>? features,
        bool italic = false,
      }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      height: height,
      color: color,
      letterSpacing: letterSpacing,
      fontStyle: italic
          ? FontStyle.italic
          : FontStyle.normal,
      fontFeatures: features,
      fontVariations: [
        FontVariation('wght', weight),
        FontVariation(
          'opsz',
          size.clamp(14.0, 32.0).toDouble(),
        ),
      ],
    );
  }

  // ----------------------------------------------------------
  // NUMERIC STYLE
  // ----------------------------------------------------------

  static TextStyle numeric(
      double size, {
        double weight = 650,
        Color color = AppColors.forest,
        double height = 1.0,
      }) {
    return inter(
      size,
      weight: weight,
      color: color,
      height: height,
      features: const [
        FontFeature.tabularFigures(),
      ],
    );
  }

  // ----------------------------------------------------------
  // HERO TITLE
  // ----------------------------------------------------------

  static TextStyle hero({
    double size = 36,
    Color color = AppColors.forest,
    bool italic = false,
  }) {
    return fraunces(
      size,
      weight: 620,
      color: color,
      height: 1.02,
      letterSpacing: -0.8,
      italic: italic,
    );
  }

  // ----------------------------------------------------------
  // SECTION TITLE
  // ----------------------------------------------------------

  static TextStyle section({
    double size = 22,
    Color color = AppColors.forest,
  }) {
    return fraunces(
      size,
      weight: 620,
      color: color,
      height: 1.12,
      letterSpacing: -0.3,
    );
  }

  // ----------------------------------------------------------
  // EYEBROW / SMALL EDITORIAL LABEL
  // ----------------------------------------------------------

  static TextStyle eyebrow({
    double size = 10,
    Color color = AppColors.moss,
  }) {
    return inter(
      size,
      weight: 750,
      color: color,
      height: 1.2,
      letterSpacing: 1.65,
    );
  }

  // ----------------------------------------------------------
  // BODY COPY
  // ----------------------------------------------------------

  static TextStyle body({
    double size = 13.5,
    Color color = AppColors.inkSoft,
    double weight = 450,
  }) {
    return inter(
      size,
      weight: weight,
      color: color,
      height: 1.5,
    );
  }

  // ----------------------------------------------------------
  // CAPTION
  // ----------------------------------------------------------

  static TextStyle caption({
    double size = 11,
    Color color = AppColors.mute,
    double weight = 500,
  }) {
    return inter(
      size,
      weight: weight,
      color: color,
      height: 1.35,
    );
  }

  // ----------------------------------------------------------
  // SENSOR VALUE
  // ----------------------------------------------------------

  static TextStyle sensorValue({
    double size = 27,
    Color color = AppColors.forest,
  }) {
    return numeric(
      size,
      weight: 750,
      color: color,
      height: 1,
    );
  }

  // ----------------------------------------------------------
  // BUTTON LABEL
  // ----------------------------------------------------------

  static TextStyle button({
    double size = 13,
    Color color = AppColors.textOnDark,
  }) {
    return inter(
      size,
      weight: 700,
      color: color,
      height: 1.15,
      letterSpacing: 0.15,
    );
  }

  // ----------------------------------------------------------
  // TEXT THEME
  // ----------------------------------------------------------

  static const TextTheme textTheme = TextTheme(
    // Editorial headings.

    displayLarge: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 44,
      height: 1.02,
      letterSpacing: -0.8,
      fontVariations: [
        FontVariation('wght', 620),
        FontVariation('opsz', 44),
        FontVariation('SOFT', 35),
        FontVariation('WONK', 1),
      ],
    ),

    displayMedium: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 36,
      height: 1.04,
      letterSpacing: -0.6,
      fontVariations: [
        FontVariation('wght', 620),
        FontVariation('opsz', 36),
        FontVariation('SOFT', 35),
        FontVariation('WONK', 1),
      ],
    ),

    displaySmall: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 32,
      height: 1.08,
      fontVariations: [
        FontVariation('wght', 620),
        FontVariation('opsz', 32),
        FontVariation('SOFT', 35),
        FontVariation('WONK', 1),
      ],
    ),

    headlineLarge: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 30,
      height: 1.1,
      letterSpacing: -0.4,
      fontVariations: [
        FontVariation('wght', 620),
        FontVariation('opsz', 30),
        FontVariation('SOFT', 35),
        FontVariation('WONK', 1),
      ],
    ),

    headlineMedium: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 26,
      height: 1.12,
      fontVariations: [
        FontVariation('wght', 620),
        FontVariation('opsz', 26),
        FontVariation('SOFT', 35),
        FontVariation('WONK', 1),
      ],
    ),

    headlineSmall: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 22,
      height: 1.16,
      fontVariations: [
        FontVariation('wght', 600),
        FontVariation('opsz', 22),
        FontVariation('SOFT', 35),
        FontVariation('WONK', 1),
      ],
    ),

    // Interface headings.

    titleLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 20,
      height: 1.25,
      fontVariations: [
        FontVariation('wght', 700),
        FontVariation('opsz', 20),
      ],
    ),

    titleMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 16,
      height: 1.3,
      fontVariations: [
        FontVariation('wght', 650),
        FontVariation('opsz', 16),
      ],
    ),

    titleSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 14,
      height: 1.3,
      fontVariations: [
        FontVariation('wght', 650),
        FontVariation('opsz', 14),
      ],
    ),

    // Body text.

    bodyLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 15,
      height: 1.5,
      fontVariations: [
        FontVariation('wght', 450),
        FontVariation('opsz', 15),
      ],
    ),

    bodyMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13.5,
      height: 1.5,
      fontVariations: [
        FontVariation('wght', 450),
        FontVariation('opsz', 14),
      ],
    ),

    bodySmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      height: 1.4,
      fontVariations: [
        FontVariation('wght', 500),
        FontVariation('opsz', 14),
      ],
    ),

    // Labels.

    labelLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      height: 1.25,
      fontVariations: [
        FontVariation('wght', 700),
        FontVariation('opsz', 14),
      ],
    ),

    labelMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      height: 1.3,
      fontVariations: [
        FontVariation('wght', 600),
        FontVariation('opsz', 14),
      ],
    ),

    labelSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 11,
      height: 1.3,
      fontVariations: [
        FontVariation('wght', 600),
        FontVariation('opsz', 14),
      ],
    ),
  );
}
