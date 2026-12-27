import 'package:material_ui/material_ui.dart';

/// Color palette from specification §5.1.
/// Never hardcode colors in widgets outside the theme layer.
abstract final class AppColors {
  // Brand & accents
  static const Color forestGreen = Color(0xFF2F6B4F);
  static const Color mintLight = Color(0xFFE3F0E6);
  static const Color droneYellow = Color(0xFFF2B01E);
  static const Color cyanScan = Color(0xFF3CCFCF);
  static const Color skyBlue = Color(0xFF8FD0F0);

  // Semantic / alerts
  static const Color roseLight = Color(0xFFF8D9D9);
  static const Color alertRed = Color(0xFFD64545);
  static const Color alertOrange = Color(0xFFF0A03A);
  static const Color alertPurple = Color(0xFF8B6FD6);

  // Light theme surfaces & text
  static const Color white = Color(0xFFFFFFFF);
  static const Color cream = Color(0xFFF6F4EC);
  static const Color textPrimaryLight = Color(0xFF1F2A24);
  static const Color textSecondaryLight = Color(0xFF5F6B65);
  static const Color disabledGreenLight = Color(0xFF8FB5A2);

  // Dark theme surfaces & text (§5.1)
  static const Color darkBackground = Color(0xFF121A16);
  static const Color darkSurface = Color(0xFF1E2B25);
  static const Color darkSkyEnd = Color(0xFF173632);
  static const Color textPrimaryDark = Color(0xFFE8F0EA);
  static const Color textSecondaryDark = Color(0xFFA7B5AC);
  static const Color accentGreenDark = Color(0xFF5FBF8F);
  static const Color disabledGreenDark = Color(0xFF345E4A);

  // Drone illustration details (§5.4)
  static const Color droneArm = Color(0xFF24322B);
  static const Color droneLightHighlight = Color(0xFFFFD166);
  static const Color birthdayGoldDark = Color(0xFFC98A00);
  static const Color birthdayTextInk = Color(0xFF1A2E23);

  // Low-poly 2.5D farm scene palette (§5.4)
  static const Color fieldGrassLight = Color(0xFFA8D49E);
  static const Color fieldGrassDark = Color(0xFF8EC285);
  static const Color wheatGold = Color(0xFFD9B64E);
  static const Color wheatRow = Color(0xFFC49E38);
  static const Color dirtPath = Color(0xFFD8C7A3);
  static const Color pondBlue = Color(0xFF5FB0DF);
  static const Color treeFoliage = Color(0xFF3E7B54);
  static const Color treeShadow = Color(0xFF2B593B);
  static const Color cameraBackdrop = Color(0xFF10201C);
}
