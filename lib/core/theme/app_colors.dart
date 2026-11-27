import 'package:material_ui/material_ui.dart';

/// AppColors defines all color constants used across the Cacao Cooperative app.
///
/// In Flutter, centralizing colors in one class helps maintain a consistent design
/// language and makes it easy to update the palette in a single place.
class AppColors {
  // Prevent instantiation of this utility class.
  AppColors._();

  // Primary Palette: Deep cacao brown inspired by roasted cacao beans.
  static const Color primary = Color(0xFF3E2312);
  static const Color primaryLight = Color(0xFF5A361F);
  static const Color primaryDark = Color(0xFF261408);

  // Background: Warm cream reminiscent of natural cacao butter and parchment.
  static const Color background = Color(0xFFFAF6F0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF3ECE1);

  // Accent: Soft gold reflecting ripe, golden cacao pods.
  static const Color accent = Color(0xFFD4A359);
  static const Color accentLight = Color(0xFFF4D49A);
  static const Color accentDark = Color(0xFFA67A32);

  // Success / Optimal: Muted forest green representing healthy cacao foliage.
  static const Color success = Color(0xFF4D7C5D);
  static const Color successLight = Color(0xFFE8F2EC);

  // Attention / Warning: Warm amber for drying batches or items needing review.
  static const Color warning = Color(0xFFD97724);
  static const Color warningLight = Color(0xFFFDF0E5);

  // Alert / Defect: Rich earthy terracotta red for defects or critical alerts.
  static const Color alert = Color(0xFFB84233);
  static const Color alertLight = Color(0xFFF9EAE8);

  // Neutral Text Colors
  static const Color textPrimary = Color(0xFF281C14);
  static const Color textSecondary = Color(0xFF6B584C);
  static const Color textMuted = Color(0xFF9E8E83);

  // Card & Border Elements
  static const Color border = Color(0xFFE6DCD1);
  static const Color shadow = Color(0x143E2312); // Soft warm shadow (8% opacity)
  static const Color cabinetGroove = Color(0xFFDCCFBF);
}
