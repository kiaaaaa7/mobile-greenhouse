import 'package:flutter/material.dart';

abstract final class AppColors {
  // Primary forest-green brand tones matching GH Monitor web.
  static const forestDeep = Color(0xFF153827);
  static const forest = Color(0xFF1F4E37);
  static const forestLight = Color(0xFF2A6648);

  static const leaf = Color(0xFF237A4B);
  static const leafDark = Color(0xFF1B5B3A);
  static const leafLight = Color(0xFFE8F5EE);

  static const moss = Color(0xFF2E8555);
  static const sage = Color(0xFFB7DEC8);
  static const sageLight = Color(0xFFDDF0E5);
  static const pistachio = Color(0xFFCDE9D9);

  static const lime = Color(0xFF34D399);
  static const limeDark = Color(0xFF059669);

  // Secondary neutral/amber accents.
  static const clay = Color(0xFFD97706);
  static const clayLight = Color(0xFFFEF3C7);
  static const bark = Color(0xFF92400E);
  static const earth = Color(0xFF6B7280);

  // Clean cool-neutral surfaces matching the web dashboard.
  static const page = Color(0xFFF6F8F7);
  static const card = Color(0xFFFFFFFF);
  static const cream = Color(0xFFF9FBFA);
  static const ivory = Color(0xFFFFFFFF);
  static const paper = Color(0xFFEEF2F0);

  static const cardWarm = Color(0xFFF8FAF9);
  static const cardGreen = Color(0xFFE8F5EE);
  static const cardDark = Color(0xFF1F4E37);

  // High-contrast slate text hierarchy (WCAG AA compliant).
  static const ink = Color(0xFF111827);
  static const inkSoft = Color(0xFF374151);
  static const mute = Color(0xFF6B7280);
  static const subtle = Color(0xFF9CA3AF);

  static const textOnDark = Color(0xFFFFFFFF);
  static const textOnGreen = Color(0xFFECFDF5);
  static const textOnLime = Color(0xFF064E3B);

  // Borders and dividers.
  static const line = Color(0xFFE5EBE7);
  static const lineSoft = Color(0xFFEDF2EF);
  static const lineDark = Color(0xFFCBD5D0);

  static const skeleton = Color(0xFFEDF1EF);

  // Semantic status colors.
  static const success = Color(0xFF15803D);
  static const successSoft = Color(0xFFE8F7EE);

  static const warning = Color(0xFFB45309);
  static const warningFill = Color(0xFFD97706);
  static const warningSoft = Color(0xFFFEF3C7);

  static const danger = Color(0xFFDC2626);
  static const dangerFill = Color(0xFFE13C58);
  static const dangerSoft = Color(0xFFFEECEE);

  static const info = Color(0xFF2563EB);
  static const infoSoft = Color(0xFFEBF2FF);
  static const blueFill = Color(0xFF3B82F6);

  // Sensor-specific accents matching the GH Monitor web cards.
  static const temperature = Color(0xFFE13C58);
  static const temperatureSoft = Color(0xFFFEECEE);

  static const humidity = Color(0xFF2563EB);
  static const humiditySoft = Color(0xFFEBF2FF);

  static const ph = Color(0xFFA855F7);
  static const phSoft = Color(0xFFF5EBFF);

  static const tds = Color(0xFFD97706);
  static const tdsSoft = Color(0xFFFEF6E4);

  static const turbidity = Color(0xFF10B981);
  static const turbiditySoft = Color(0xFFE6FAF5);

  static const lux = Color(0xFFF59E0B);
  static const luxSoft = Color(0xFFFEF6E4);

  static const water = Color(0xFF16A34A);
  static const waterSoft = Color(0xFFE8F7EE);

  // Subtle functional gradients kept for component compatibility.
  static const forestGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF255B41),
      Color(0xFF1F4E37),
      Color(0xFF153827),
    ],
  );

  static const sageGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFE8F5EE),
      Color(0xFFD4ECE0),
    ],
  );

  static const creamGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFF6F8F7),
    ],
  );

  static const limeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF34D399),
      Color(0xFF10B981),
    ],
  );

  static const glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xE6FFFFFF),
      Color(0xCCFFFFFF),
    ],
  );

  // Restrained elevation shadows.
  static const cardShadow = BoxShadow(
    color: Color(0x0A0F172A),
    blurRadius: 10,
    offset: Offset(0, 2),
  );

  static const softShadow = BoxShadow(
    color: Color(0x0D0F172A),
    blurRadius: 16,
    offset: Offset(0, 4),
  );

  static const floatingShadow = BoxShadow(
    color: Color(0x140F172A),
    blurRadius: 20,
    offset: Offset(0, 8),
  );

  static const greenGlow = BoxShadow(
    color: Color(0x1F1F4E37),
    blurRadius: 12,
    offset: Offset(0, 4),
  );

  // Overlay colors.
  static const glassWhite = Color(0xF2FFFFFF);
  static const glassGreen = Color(0x261F4E37);
  static const leafOverlay = Color(0x1A237A4B);
  static const darkOverlay = Color(0x52111827);
}
