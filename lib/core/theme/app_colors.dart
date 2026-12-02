
import 'package:flutter/material.dart';

// ============================================================
// GREENTEA BOTANICAL COLOR SYSTEM
// ============================================================

abstract final class AppColors {
  // ----------------------------------------------------------
  // PRIMARY BOTANICAL COLORS
  // ----------------------------------------------------------

  static const forestDeep = Color(0xFF192F23);
  static const forest = Color(0xFF294C32);
  static const forestLight = Color(0xFF3D6042);

  static const leaf = Color(0xFF456B48);
  static const leafDark = Color(0xFF294A32);
  static const leafLight = Color(0xFFE5EBDD);

  static const moss = Color(0xFF71885E);
  static const sage = Color(0xFFA8B99A);
  static const sageLight = Color(0xFFD8E0CD);
  static const pistachio = Color(0xFFCBD9B4);

  static const lime = Color(0xFFD5F36A);
  static const limeDark = Color(0xFF637B20);

  // ----------------------------------------------------------
  // NATURAL EARTH COLORS
  // ----------------------------------------------------------

  static const clay = Color(0xFFB87C55);
  static const clayLight = Color(0xFFE8D2BE);
  static const bark = Color(0xFF80634A);
  static const earth = Color(0xFFA18A6D);

  // ----------------------------------------------------------
  // BACKGROUND AND SURFACES
  // ----------------------------------------------------------

  static const page = Color(0xFFF2EFE5);
  static const card = Color(0xFFFFFEF9);
  static const cream = Color(0xFFF7F2E7);
  static const ivory = Color(0xFFFFFCF3);
  static const paper = Color(0xFFEAE5D7);

  static const cardWarm = Color(0xFFF8F4E9);
  static const cardGreen = Color(0xFFE5EBDD);
  static const cardDark = Color(0xFF294C32);

  // ----------------------------------------------------------
  // TEXT COLORS
  // ----------------------------------------------------------

  static const ink = Color(0xFF26342A);
  static const inkSoft = Color(0xFF435347);
  static const mute = Color(0xFF788174);
  static const subtle = Color(0xFFA5A99B);

  static const textOnDark = Color(0xFFF7F2E7);
  static const textOnGreen = Color(0xFFE7EDDF);
  static const textOnLime = Color(0xFF293B24);

  // ----------------------------------------------------------
  // BORDER AND DIVIDER
  // ----------------------------------------------------------

  static const line = Color(0xFFDDDCCF);
  static const lineSoft = Color(0xFFE9E6DA);
  static const lineDark = Color(0xFF66775D);

  static const skeleton = Color(0xFFE8E7DC);

  // ----------------------------------------------------------
  // STATUS COLORS
  // ----------------------------------------------------------

  static const success = Color(0xFF3D704B);
  static const successSoft = Color(0xFFE4EDDF);

  static const warning = Color(0xFF956020);
  static const warningFill = Color(0xFFB77A36);
  static const warningSoft = Color(0xFFF5E9D4);

  static const danger = Color(0xFFA5413B);
  static const dangerFill = Color(0xFFB64C45);
  static const dangerSoft = Color(0xFFF5E3DE);

  static const info = Color(0xFF487E9C);
  static const infoSoft = Color(0xFFE1EBED);
  static const blueFill = Color(0xFF3E7FC9);

  // ----------------------------------------------------------
  // SENSOR-SPECIFIC COLORS
  // ----------------------------------------------------------

  static const temperature = Color(0xFFC47A45);
  static const temperatureSoft = Color(0xFFF3E5D8);

  static const humidity = Color(0xFF568C8A);
  static const humiditySoft = Color(0xFFE1EEEE);

  static const ph = Color(0xFF83709B);
  static const phSoft = Color(0xFFECE6F2);

  static const tds = Color(0xFF557CA8);
  static const tdsSoft = Color(0xFFE5EBF3);

  static const turbidity = Color(0xFF9B7955);
  static const turbiditySoft = Color(0xFFF0E8DE);

  static const lux = Color(0xFFB18B39);
  static const luxSoft = Color(0xFFF4EDD6);

  // ----------------------------------------------------------
  // GRADIENTS
  // ----------------------------------------------------------

  static const forestGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF466C48),
      Color(0xFF294C32),
      Color(0xFF192F23),
    ],
  );

  static const sageGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFDDE6D2),
      Color(0xFFB8C9A7),
      Color(0xFF8EA17D),
    ],
  );

  static const creamGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFFCF3),
      Color(0xFFF1EBDD),
    ],
  );

  static const limeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFE7F78C),
      Color(0xFFD5F36A),
    ],
  );

  static const glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xCCFFFFFF),
      Color(0x66FFFFFF),
      Color(0x33D8E5C4),
    ],
  );

  // ----------------------------------------------------------
  // SHADOWS
  // ----------------------------------------------------------

  static const cardShadow = BoxShadow(
    color: Color(0x142A3B2D),
    blurRadius: 14,
    offset: Offset(0, 6),
  );

  static const softShadow = BoxShadow(
    color: Color(0x102A3B2D),
    blurRadius: 24,
    offset: Offset(0, 10),
  );

  static const floatingShadow = BoxShadow(
    color: Color(0x2630442D),
    blurRadius: 28,
    offset: Offset(0, 13),
  );

  static const greenGlow = BoxShadow(
    color: Color(0x407F9B58),
    blurRadius: 25,
    spreadRadius: -5,
    offset: Offset(0, 8),
  );

  // ----------------------------------------------------------
  // DECORATIVE TRANSPARENCY COLORS
  // ----------------------------------------------------------

  static const glassWhite = Color(0xBFFFFFFF);
  static const glassGreen = Color(0x55718B61);
  static const leafOverlay = Color(0x33718B61);
  static const darkOverlay = Color(0x52192F23);
}
