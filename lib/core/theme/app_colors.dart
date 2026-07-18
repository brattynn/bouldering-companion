import 'package:flutter/material.dart';

/// Cocoa / denim / chocolate palette (assets/cocoa-denim-chocolate-color-
/// palette.avif). The five base hues are used as-is for the anchor roles;
/// "Light"/"Dark" variants are derived by shifting HSL lightness to clear
/// WCAG AA contrast (4.5:1) in whichever theme mode uses them — see
/// app_theme.dart for how each role is wired into the ColorScheme.
class AppColors {
  AppColors._();

  // Primary — chocolate brown. CTAs, FAB, primary buttons.
  static const chocolate = Color(0xFF5A3B2C);
  static const chocolateLight = Color(0xFFA17E67);

  // Secondary — denim blue. Secondary actions, nav rail selection.
  static const denim = Color(0xFF2F3E56);
  static const denimLight = Color(0xFF6E87B0);

  // Tertiary — warm cocoa tan. V-rating badge, sent badge. Nowhere else.
  static const cocoaTan = Color(0xFFB59986);
  static const cocoaTanLight = Color(0xFFCCB9AC);

  // Error — deep brick red, kept from the prior palette: the new palette
  // has no red, and delete/archive actions need a clear danger signal.
  static const brickRed = Color(0xFF9C3B2E);
  static const brickRedLight = Color(0xFFC46B5C);

  // Highlight — soft cocoa blush. Cards, badges, subtle containers.
  static const highlight = Color(0xFFCFC4BD);
  static const highlightDark = Color(0xFF38251B);

  // Pre-blended (opaque) surface containers for the light theme. Material 3
  // widgets like DatePickerDialog paint their background directly from
  // surfaceContainer/surfaceContainerHigh, so these must be solid colors —
  // an alpha-blended `highlight` here made system dialogs read as
  // translucent, letting the page underneath bleed through.
  static const surfaceContainer = Color(0xFFE1D9D0);
  static const surfaceContainerHigh = Color(0xFFDFD6CE);

  // Surfaces
  static const cream = Color(0xFFE7E0D7);
  static const espresso = Color(0xFF2A1A14);
  static const espressoLight = Color(0xFF422920);
}
