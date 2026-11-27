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

  // App Bar & Bottom Panel: Lighter, warmer brown (#6D4C41)
  static const Color appBarBg = Color(0xFF6D4C41);
  static const Color bottomPanelBg = Color(0xFF6D4C41);
  static const Color onAppBar = Color(0xFFFFF8EC);

  // Background: Light warm cream (#FAF6F0) returning to the clean, open look
  static const Color background = Color(0xFFFAF6F0);

  // Card Surfaces: Pure / warm cream (#FFF8EC / #FFFFFF)
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardSurface = Color(0xFFFFF8EC);
  static const Color surfaceVariant = Color(0xFFF3ECE1);

  // Accent & Buttons: Refined gold (#C9A227) used sparingly
  static const Color buttonGold = Color(0xFFC9A227);
  static const Color accent = Color(0xFFD4A359);
  static const Color accentLight = Color(0xFFF4D49A);
  static const Color accentDark = Color(0xFFA67A32);

  // Success / Optimal / Positive Forecast: Muted forest green
  static const Color success = Color(0xFF4D7C5D);
  static const Color successLight = Color(0xFFE8F2EC);
  static const Color forecastPositive = Color(0xFF2E7D32);
  static const Color forecastPositiveLight = Color(0xFFE8F5E9);

  // Attention / Warning: Warm amber for drying batches or items needing review.
  static const Color warning = Color(0xFFD97724);
  static const Color warningLight = Color(0xFFFDF0E5);

  // Alert / Defect / Negative Forecast: Rich earthy terracotta / red
  static const Color alert = Color(0xFFB84233);
  static const Color alertLight = Color(0xFFF9EAE8);
  static const Color forecastNegative = Color(0xFFC62828);
  static const Color forecastNegativeLight = Color(0xFFFFEBEE);

  // Neutral Text Colors
  static const Color textPrimary = Color(0xFF281C14);
  static const Color textSecondary = Color(0xFF6B584C);
  static const Color textMuted = Color(0xFF8D7B6F);

  // Card & Border Elements: Slightly darker border for crisp thicker outlines
  static const Color border = Color(0xFFD7CCC8);
  static const Color shadow = Color(0x143E2312); // Soft warm shadow
  static const Color cabinetGroove = Color(0xFFDCCFBF);
}
