import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Fraunces carries the organic, editorial voice. Inter carries the interface,
/// body copy, and every number that changes in real time.
abstract final class AppType {
  static TextStyle fraunces(
    double size, {
    double weight = 560,
    Color color = AppColors.ink,
    double height = 1.08,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: 'Fraunces',
      fontSize: size,
      height: height,
      color: color,
      letterSpacing: letterSpacing,
      fontVariations: [
        FontVariation('wght', weight),
        FontVariation('opsz', size.clamp(9, 144)),
        const FontVariation('SOFT', 30),
        const FontVariation('WONK', 0),
      ],
    );
  }

  static TextStyle inter(
    double size, {
    double weight = 450,
    Color color = AppColors.ink,
    double height = 1.42,
    double? letterSpacing,
    List<FontFeature>? features,
  }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      height: height,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: features,
      fontVariations: [
        FontVariation('wght', weight),
        FontVariation('opsz', size.clamp(14, 32)),
      ],
    );
  }

  /// Tabular figures keep live readings from shifting sideways.
  static TextStyle numeric(
    double size, {
    double weight = 600,
    Color color = AppColors.ink,
    double height = 1.0,
  }) {
    return inter(
      size,
      weight: weight,
      color: color,
      height: height,
      features: const [FontFeature.tabularFigures()],
    );
  }

  static const TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 44,
      height: 1.02,
      letterSpacing: -0.6,
      fontVariations: [
        FontVariation('wght', 560),
        FontVariation('opsz', 44),
        FontVariation('SOFT', 30),
        FontVariation('WONK', 0),
      ],
    ),
    displayMedium: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 36,
      height: 1.04,
      letterSpacing: -0.4,
      fontVariations: [
        FontVariation('wght', 560),
        FontVariation('opsz', 36),
        FontVariation('SOFT', 30),
        FontVariation('WONK', 0),
      ],
    ),
    headlineLarge: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 30,
      height: 1.1,
      letterSpacing: -0.3,
      fontVariations: [
        FontVariation('wght', 560),
        FontVariation('opsz', 30),
        FontVariation('SOFT', 30),
        FontVariation('WONK', 0),
      ],
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 26,
      height: 1.12,
      fontVariations: [
        FontVariation('wght', 560),
        FontVariation('opsz', 26),
        FontVariation('SOFT', 30),
        FontVariation('WONK', 0),
      ],
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 22,
      height: 1.16,
      fontVariations: [
        FontVariation('wght', 540),
        FontVariation('opsz', 22),
        FontVariation('SOFT', 30),
        FontVariation('WONK', 0),
      ],
    ),
    titleLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 20,
      height: 1.25,
      fontVariations: [FontVariation('wght', 650), FontVariation('opsz', 20)],
    ),
    titleMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 16,
      height: 1.3,
      fontVariations: [FontVariation('wght', 600), FontVariation('opsz', 16)],
    ),
    titleSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 14,
      height: 1.3,
      fontVariations: [FontVariation('wght', 600), FontVariation('opsz', 14)],
    ),
    bodyLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 15,
      height: 1.45,
      fontVariations: [FontVariation('wght', 450), FontVariation('opsz', 15)],
    ),
    bodyMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13.5,
      height: 1.45,
      fontVariations: [FontVariation('wght', 450), FontVariation('opsz', 14)],
    ),
    bodySmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      height: 1.4,
      fontVariations: [FontVariation('wght', 450), FontVariation('opsz', 14)],
    ),
    labelLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      height: 1.25,
      fontVariations: [FontVariation('wght', 600), FontVariation('opsz', 14)],
    ),
    labelMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      height: 1.3,
      fontVariations: [FontVariation('wght', 550), FontVariation('opsz', 14)],
    ),
    labelSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 11.5,
      height: 1.3,
      fontVariations: [FontVariation('wght', 550), FontVariation('opsz', 14)],
    ),
  );
}
