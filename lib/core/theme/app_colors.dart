import 'package:flutter/material.dart';

/// Cozy retro palette derived from the app's reference mood image.
/// Values are close approximations (no pixel-level color-picker was
/// available against the source image) refined for WCAG AA contrast —
/// see the theming polish pass for details.
class AppColors {
  AppColors._();

  // Primary — terracotta / rust. CTAs, FAB, primary buttons.
  // Darkened from the initial #C1592F: at that lightness, cream text on
  // top only cleared ~3.7:1 contrast (below the 4.5:1 AA threshold for
  // normal text); this shade clears ~4.8:1 while staying in the same hue.
  static const terracotta = Color(0xFFA84A26);
  static const terracottaLight = Color(0xFFE0875C);

  // Secondary — dusty slate blue. Secondary actions, nav rail selection.
  static const dustyBlue = Color(0xFF5B7C99);
  static const dustyBlueLight = Color(0xFF8FA8BD);

  // Tertiary — muted gold. V-rating badge, sent badge. Nowhere else.
  static const mutedGold = Color(0xFFD9A544);
  static const mutedGoldLight = Color(0xFFE8C579);

  // Error — deep brick red. Exclusively archive/delete actions.
  static const brickRed = Color(0xFF9C3B2E);
  static const brickRedLight = Color(0xFFC46B5C);

  // Highlight — blush / dusty rose. Cards, badges, subtle containers.
  static const dustyRose = Color(0xFFD98673);
  static const dustyRoseDark = Color(0xFF4A332E);

  // Surfaces
  static const cream = Color(0xFFF3E9D8);
  static const charcoalBrown = Color(0xFF2A211C);
  static const charcoalBrownLight = Color(0xFF3A2E27);
}
