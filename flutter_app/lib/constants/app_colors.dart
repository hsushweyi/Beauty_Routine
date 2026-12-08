import 'package:flutter/material.dart';

/// Botanical Sage & Olive palette matching the Figma UI design,
/// with WCAG 2.1 AA contrast across Light and Dark modes.
class AppColors {
  AppColors._();

  // Light Theme Palette (Botanical Sage & Cream)
  static const Color lightBackground = Color(0xFFF3F6EA);
  static const Color lightSurface = Color(0xFFF8FAF2);
  static const Color lightSageCard = Color(0xFFDCE5C7);
  static const Color lightNavBar = Color(0xFFEEF3E4);
  static const Color lightNavPill = Color(0xFFDAE4C6);
  static const Color lightNavBorder = Color(0xFFC4D1B0);
  static const Color lightPrimary = Color(0xFF5F733A);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightSecondary = Color(0xFF4E663A);
  static const Color lightTextPrimary = Color(0xFF151A11);
  static const Color lightTextSecondary = Color(0xFF5D6E42);
  static const Color lightOutline = Color(0xFF6A7F46);
  static const Color lightDivider = Color(0xFF839660);

  // Dark Theme Palette (Deep Botanical Forest — WCAG AA compliant)
  static const Color darkBackground = Color(0xFF131810);
  static const Color darkSurface = Color(0xFF1C2318);
  static const Color darkSageCard = Color(0xFF252E1F);
  static const Color darkNavBar = Color(0xFF192015);
  static const Color darkNavPill = Color(0xFF303C28);
  static const Color darkNavBorder = Color(0xFF3B4A31);
  static const Color darkPrimary = Color(0xFF9CB86B);
  static const Color darkOnPrimary = Color(0xFF131810);
  static const Color darkSecondary = Color(0xFFB5CC8A);
  static const Color darkTextPrimary = Color(0xFFF1F5EA);
  static const Color darkTextSecondary = Color(0xFFB5C49E);
  static const Color darkOutline = Color(0xFF5D7047);
  static const Color darkDivider = Color(0xFF435235);

  // Accents from Figma UI
  static const Color alarmOrange = Color(0xFFE07822);
  static const Color deleteYellow = Color(0xFFEFE028);
  static const Color snoozeHighlight = Color(0xFF76B022);
  static const Color calendarSunday = Color(0xFFD6453A);
  static const Color calendarSaturday = Color(0xFF2878C0);

  // Status Colors (PAO Expiry & Ingredient Conflict Alerts)
  static const Color statusActive = Color(0xFF3E6E2B);
  static const Color statusActiveDark = Color(0xFF7BD461);
  static const Color statusWarning = Color(0xFFB45309);
  static const Color statusWarningDark = Color(0xFFFBBF24);
  static const Color statusDanger = Color(0xFFB91C1C);
  static const Color statusDangerDark = Color(0xFFF87171);

  // Adaptive helpers
  static Color sageCard(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSageCard : lightSageCard;

  static Color sheetSurface(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurface : lightSurface;

  static Color primaryOlive(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkPrimary : lightPrimary;

  static Color outlineOlive(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkOutline : lightOutline;

  static Color textPrimary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTextPrimary : lightTextPrimary;

  static Color textSecondary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTextSecondary : lightTextSecondary;
}
