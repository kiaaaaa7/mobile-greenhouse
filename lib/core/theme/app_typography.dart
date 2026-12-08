import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppType {
  static TextStyle heading(
    double size, {
    double weight = 700,
    Color color = AppColors.ink,
    double height = 1.2,
    double? letterSpacing,
    bool italic = false,
  }) {
    return inter(
      size,
      weight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing ?? -0.3,
      italic: italic,
    );
  }

  // Display headings use crisp bold Inter to match GH Monitor web.
  static TextStyle fraunces(
    double size, {
    double weight = 700,
    Color color = AppColors.ink,
    double height = 1.15,
    double? letterSpacing,
    bool italic = false,
  }) {
    return inter(
      size,
      weight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing ?? -0.35,
      italic: italic,
    );
  }

  static TextStyle inter(
    double size, {
    double weight = 450,
    Color color = AppColors.ink,
    double height = 1.4,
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
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      fontFeatures: features,
      fontVariations: [
        FontVariation('wght', weight),
        FontVariation('opsz', size.clamp(14.0, 32.0).toDouble()),
      ],
    );
  }

  static TextStyle numeric(
    double size, {
    double weight = 700,
    Color color = AppColors.ink,
    double height = 1.05,
  }) {
    return inter(
      size,
      weight: weight,
      color: color,
      height: height,
      letterSpacing: -0.5,
      features: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle hero({
    double size = 28,
    Color color = AppColors.ink,
    bool italic = false,
  }) {
    return inter(
      size,
      weight: 700,
      color: color,
      height: 1.12,
      letterSpacing: -0.6,
      italic: italic,
    );
  }

  static TextStyle section({
    double size = 20,
    Color color = AppColors.ink,
  }) {
    return inter(
      size,
      weight: 700,
      color: color,
      height: 1.2,
      letterSpacing: -0.35,
    );
  }

  static TextStyle eyebrow({
    double size = 10.5,
    Color color = AppColors.leaf,
  }) {
    return inter(
      size,
      weight: 700,
      color: color,
      height: 1.2,
      letterSpacing: 0.9,
    );
  }

  static TextStyle body({
    double size = 13.5,
    Color color = AppColors.inkSoft,
    double weight = 450,
  }) {
    return inter(
      size,
      weight: weight,
      color: color,
      height: 1.45,
    );
  }

  static TextStyle caption({
    double size = 11.5,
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

  static TextStyle sensorValue({
    double size = 26,
    Color color = AppColors.ink,
  }) {
    return numeric(
      size,
      weight: 750,
      color: color,
      height: 1.05,
    );
  }

  static TextStyle button({
    double size = 13,
    Color color = AppColors.textOnDark,
  }) {
    return inter(
      size,
      weight: 600,
      color: color,
      height: 1.15,
      letterSpacing: 0.1,
    );
  }

  static const TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 36,
      height: 1.1,
      letterSpacing: -0.7,
      fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 32)],
    ),
    displayMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 30,
      height: 1.12,
      letterSpacing: -0.5,
      fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 30)],
    ),
    displaySmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 26,
      height: 1.15,
      letterSpacing: -0.4,
      fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 26)],
    ),
    headlineLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 24,
      height: 1.18,
      letterSpacing: -0.35,
      fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 24)],
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 21,
      height: 1.2,
      letterSpacing: -0.3,
      fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 21)],
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 18,
      height: 1.22,
      letterSpacing: -0.2,
      fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 18)],
    ),
    titleLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 18,
      height: 1.25,
      fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 18)],
    ),
    titleMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 15,
      height: 1.3,
      fontVariations: [FontVariation('wght', 650), FontVariation('opsz', 15)],
    ),
    titleSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13.5,
      height: 1.3,
      fontVariations: [FontVariation('wght', 650), FontVariation('opsz', 14)],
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
      fontVariations: [FontVariation('wght', 500), FontVariation('opsz', 14)],
    ),
    labelLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      height: 1.25,
      fontVariations: [FontVariation('wght', 650), FontVariation('opsz', 14)],
    ),
    labelMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      height: 1.3,
      fontVariations: [FontVariation('wght', 600), FontVariation('opsz', 14)],
    ),
    labelSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 11,
      height: 1.3,
      fontVariations: [FontVariation('wght', 600), FontVariation('opsz', 14)],
    ),
  );
}
