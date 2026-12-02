
import 'package:flutter/cupertino.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

// ============================================================
// GREENTEA SHAPE SYSTEM
// ============================================================

abstract final class AppRadius {
  // Standard components.
  static const card = 22.0;
  static const inner = 17.0;
  static const control = 15.0;
  static const chip = 999.0;
  static const sheet = 28.0;

  // Additional shape sizes.
  static const compact = 11.0;
  static const hero = 30.0;
  static const large = 36.0;
}

// ============================================================
// GREENTEA APP THEME
// ============================================================

abstract final class AppTheme {
  static ThemeData light() {
    // --------------------------------------------------------
    // COLOR SCHEME
    // --------------------------------------------------------

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.forest,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.forest,
      onPrimary: AppColors.textOnDark,
      primaryContainer: AppColors.leafLight,
      onPrimaryContainer: AppColors.forestDeep,

      secondary: AppColors.clay,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.clayLight,
      onSecondaryContainer: AppColors.bark,

      tertiary: AppColors.moss,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.sageLight,
      onTertiaryContainer: AppColors.forest,

      error: AppColors.danger,
      onError: Colors.white,
      errorContainer: AppColors.dangerSoft,
      onErrorContainer: AppColors.danger,

      surface: AppColors.page,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.mute,

      surfaceContainerLowest: AppColors.card,
      surfaceContainerLow: AppColors.cream,
      surfaceContainer: AppColors.cardWarm,
      surfaceContainerHigh: AppColors.paper,
      surfaceContainerHighest: AppColors.skeleton,

      outline: AppColors.line,
      outlineVariant: AppColors.lineSoft,

      shadow: AppColors.forestDeep,
      scrim: AppColors.darkOverlay,

      inverseSurface: AppColors.forestDeep,
      onInverseSurface: AppColors.cream,
      inversePrimary: AppColors.lime,
    );

    // --------------------------------------------------------
    // BASE TEXT THEME
    // --------------------------------------------------------

    final baseText = AppType.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.forest,
    );

    // --------------------------------------------------------
    // THEME DATA
    // --------------------------------------------------------

    return ThemeData(
      useMaterial3: true,

      colorScheme: scheme,
      textTheme: baseText,

      fontFamily: 'Inter',

      scaffoldBackgroundColor: AppColors.page,
      canvasColor: AppColors.page,
      cardColor: AppColors.card,

      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,

      dividerColor: AppColors.line,

      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,

      // ------------------------------------------------------
      // GLOBAL ICONS
      // ------------------------------------------------------

      iconTheme: const IconThemeData(
        color: AppColors.forest,
        size: 22,
      ),

      // ------------------------------------------------------
      // APP BAR
      // ------------------------------------------------------

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.page,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppType.fraunces(
          22,
          weight: 620,
          color: AppColors.forest,
        ),
        iconTheme: const IconThemeData(
          color: AppColors.forest,
          size: 23,
        ),
      ),

      // ------------------------------------------------------
      // DIVIDER
      // ------------------------------------------------------

      dividerTheme: const DividerThemeData(
        color: AppColors.lineSoft,
        thickness: 0.8,
        space: 1,
      ),

      // ------------------------------------------------------
      // BOTTOM SHEET
      // ------------------------------------------------------

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.card,
        modalBarrierColor: Color(0x66192F23),
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),

      // ------------------------------------------------------
      // DIALOG
      // ------------------------------------------------------

      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(AppRadius.large),
          ),
        ),
      ),

      // ------------------------------------------------------
      // SNACKBAR
      // ------------------------------------------------------

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.forestDeep,
        contentTextStyle: AppType.inter(
          13,
          weight: 500,
          color: AppColors.cream,
        ),
        actionTextColor: AppColors.lime,
        behavior: SnackBarBehavior.floating,
        elevation: 5,
        insetPadding: const EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),

      // ------------------------------------------------------
      // FILLED BUTTON
      // ------------------------------------------------------

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: 23,
            vertical: 12,
          ),
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.textOnDark,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.mute,
          elevation: 0,
          textStyle: AppType.inter(
            14,
            weight: 650,
            color: AppColors.textOnDark,
          ),
          shape: const StadiumBorder(),
        ),
      ),

      // ------------------------------------------------------
      // OUTLINED BUTTON
      // ------------------------------------------------------

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(
            horizontal: 19,
            vertical: 11,
          ),
          foregroundColor: AppColors.forest,
          side: const BorderSide(
            color: AppColors.line,
            width: 1,
          ),
          textStyle: AppType.inter(
            13,
            weight: 650,
          ),
          shape: const StadiumBorder(),
        ),
      ),

      // ------------------------------------------------------
      // TEXT BUTTON
      // ------------------------------------------------------

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
          ),
          foregroundColor: AppColors.leaf,
          textStyle: AppType.inter(
            13,
            weight: 650,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),

      // ------------------------------------------------------
      // ICON BUTTON
      // ------------------------------------------------------

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: AppColors.forest,
          shape: const CircleBorder(),
        ),
      ),

      // ------------------------------------------------------
      // INPUT DECORATION
      // ------------------------------------------------------

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),

        hintStyle: AppType.inter(
          13,
          color: AppColors.mute,
        ),

        labelStyle: AppType.inter(
          12,
          weight: 550,
          color: AppColors.mute,
        ),

        floatingLabelStyle: AppType.inter(
          12,
          weight: 650,
          color: AppColors.forest,
        ),

        prefixIconColor: AppColors.moss,
        suffixIconColor: AppColors.moss,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppRadius.control,
          ),
          borderSide: const BorderSide(
            color: AppColors.line,
          ),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppRadius.control,
          ),
          borderSide: const BorderSide(
            color: AppColors.lineSoft,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppRadius.control,
          ),
          borderSide: const BorderSide(
            color: AppColors.leaf,
            width: 1.5,
          ),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppRadius.control,
          ),
          borderSide: const BorderSide(
            color: AppColors.danger,
          ),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppRadius.control,
          ),
          borderSide: const BorderSide(
            color: AppColors.danger,
            width: 1.5,
          ),
        ),

        errorStyle: AppType.inter(
          11,
          color: AppColors.danger,
        ),
      ),

      // ------------------------------------------------------
      // SWITCH
      // ------------------------------------------------------

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
              (states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.page;
            }

            return Colors.white;
          },
        ),

        trackColor: WidgetStateProperty.resolveWith(
              (states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.line;
            }

            if (states.contains(WidgetState.selected)) {
              return AppColors.forest;
            }

            return AppColors.paper;
          },
        ),

        trackOutlineColor:
        const WidgetStatePropertyAll(
          Colors.transparent,
        ),

        materialTapTargetSize:
        MaterialTapTargetSize.padded,
      ),

      // ------------------------------------------------------
      // PROGRESS INDICATOR
      // ------------------------------------------------------

      progressIndicatorTheme:
      const ProgressIndicatorThemeData(
        color: AppColors.leaf,
        linearTrackColor: AppColors.skeleton,
        circularTrackColor: AppColors.skeleton,
      ),

      // ------------------------------------------------------
      // TEXT SELECTION
      // ------------------------------------------------------

      textSelectionTheme:
      const TextSelectionThemeData(
        cursorColor: AppColors.leaf,
        selectionColor: AppColors.sageLight,
        selectionHandleColor: AppColors.leaf,
      ),

      // ------------------------------------------------------
      // TOOLTIP
      // ------------------------------------------------------

      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(
          milliseconds: 350,
        ),
        textStyle: AppType.inter(
          11,
          color: AppColors.cream,
        ),
        decoration: BoxDecoration(
          color: AppColors.forestDeep,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            AppColors.cardShadow,
          ],
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
      ),

      // ------------------------------------------------------
      // PAGE TRANSITIONS
      // ------------------------------------------------------

      pageTransitionsTheme:
      const PageTransitionsTheme(
        builders: {
          TargetPlatform.android:
          FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS:
          CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
