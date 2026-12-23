import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Light and dark themes for Brigi+ Scan (§5.1 & §5.2).
abstract final class AppTheme {
  static const double _cardRadius = 20;
  static const double _buttonRadius = 18;

  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.forestGreen,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.mintLight,
      onPrimaryContainer: AppColors.forestGreen,
      secondary: AppColors.droneYellow,
      onSecondary: AppColors.textPrimaryLight,
      secondaryContainer: Color(0xFFFFF1CC),
      onSecondaryContainer: AppColors.textPrimaryLight,
      tertiary: AppColors.cyanScan,
      onTertiary: AppColors.textPrimaryLight,
      error: AppColors.alertRed,
      onError: AppColors.white,
      errorContainer: AppColors.roseLight,
      onErrorContainer: AppColors.alertRed,
      surface: AppColors.white,
      onSurface: AppColors.textPrimaryLight,
      onSurfaceVariant: AppColors.textSecondaryLight,
      outline: Color(0xFFD5DFD8),
      outlineVariant: Color(0xFFE6ECE8),
      surfaceContainerLowest: AppColors.white,
      surfaceContainerLow: AppColors.cream,
      surfaceContainer: AppColors.mintLight,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.cream,
      textTheme: _buildTextTheme(
        AppColors.textPrimaryLight,
        AppColors.textSecondaryLight,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimaryLight,
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.forestGreen,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.disabledGreenLight,
          disabledForegroundColor: AppColors.white,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_buttonRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forestGreen,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.disabledGreenLight,
          disabledForegroundColor: AppColors.white,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_buttonRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  static ThemeData get dark {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.accentGreenDark,
      onPrimary: AppColors.darkBackground,
      primaryContainer: Color(0xFF233A2E),
      onPrimaryContainer: AppColors.textPrimaryDark,
      secondary: AppColors.droneYellow,
      onSecondary: AppColors.darkBackground,
      secondaryContainer: Color(0xFF473712),
      onSecondaryContainer: AppColors.droneYellow,
      tertiary: AppColors.cyanScan,
      onTertiary: AppColors.darkBackground,
      error: AppColors.alertRed,
      onError: AppColors.white,
      errorContainer: Color(0xFF4A2020),
      onErrorContainer: AppColors.roseLight,
      surface: AppColors.darkSurface,
      onSurface: AppColors.textPrimaryDark,
      onSurfaceVariant: AppColors.textSecondaryDark,
      outline: Color(0xFF33473C),
      outlineVariant: Color(0xFF25352C),
      surfaceContainerLowest: AppColors.darkBackground,
      surfaceContainerLow: Color(0xFF17221C),
      surfaceContainer: AppColors.darkSurface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      textTheme: _buildTextTheme(
        AppColors.textPrimaryDark,
        AppColors.textSecondaryDark,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimaryDark,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentGreenDark,
          foregroundColor: AppColors.darkBackground,
          disabledBackgroundColor: AppColors.disabledGreenDark,
          disabledForegroundColor: AppColors.textSecondaryDark,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_buttonRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accentGreenDark,
          foregroundColor: AppColors.darkBackground,
          disabledBackgroundColor: AppColors.disabledGreenDark,
          disabledForegroundColor: AppColors.textSecondaryDark,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_buttonRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      headlineLarge: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        color: primary,
        letterSpacing: -0.5,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: primary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: secondary,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: secondary,
      ),
    );
  }
}
