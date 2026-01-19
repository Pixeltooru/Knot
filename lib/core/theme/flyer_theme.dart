import 'package:flutter/material.dart';

/// Flyer Design System - Modern, clean UI theme
/// Использует компоненты из flutter_chat_ui и flutter_firebase_chat_core
class FlyerTheme {
  // Brand Colors - Default Theme
  static const Color primaryBlue = Color(0xFF0066FF); // Синий
  static const Color primaryDark = Color(0xFF0052CC); // Тёмный синий
  static const Color primaryLight = Color(0xFF3385FF); // Светлый синий
  
  static const Color secondaryPurple = Color(0xFF7C3AED); // Фиолетовый
  static const Color secondaryPink = Color(0xFFEC4899); // Розовый
  
  static const Color accentGreen = Color(0xFF10B981); // Зелёный
  static const Color accentOrange = Color(0xFFFF6B35); // Оранжевый
  static const Color accentYellow = Color(0xFFFBBF24); // Жёлтый
  
  // Neutral Colors
  static const Color neutral900 = Color(0xFF111827);
  static const Color neutral800 = Color(0xFF1F2937);
  static const Color neutral700 = Color(0xFF374151);
  static const Color neutral600 = Color(0xFF4B5563);
  static const Color neutral500 = Color(0xFF6B7280);
  static const Color neutral400 = Color(0xFF9CA3AF);
  static const Color neutral300 = Color(0xFFD1D5DB);
  static const Color neutral200 = Color(0xFFE5E7EB);
  static const Color neutral100 = Color(0xFFF3F4F6);
  static const Color neutral50 = Color(0xFFF9FAFB);
  
  // Semantic Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);
  
  // Spacing
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double space48 = 48.0;
  static const double space64 = 64.0;
  
  // Border Radius
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 24.0;
  static const double radiusFull = 9999.0;
  
  // Shadows
  static List<BoxShadow> shadowSmall = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.05),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];
  
  static List<BoxShadow> shadowMedium = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];
  
  static List<BoxShadow> shadowLarge = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.15),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
  
  // Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      
      colorScheme: const ColorScheme.light(
        primary: primaryBlue,
        primaryContainer: primaryLight,
        secondary: secondaryPurple,
        secondaryContainer: Color(0xFFE9D5FF),
        tertiary: secondaryPink,
        error: error,
        surface: Colors.white,
        surfaceContainerHighest: neutral100,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: neutral900,
        onSurfaceVariant: neutral600,
        outline: neutral300,
      ),
      
      scaffoldBackgroundColor: neutral50,
      
      // AppBar Theme
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: neutral900,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: neutral900,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      
      // Card Theme
      cardTheme: const CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusMedium)),
          side: BorderSide(color: neutral200, width: 1),
        ),
        color: Colors.white,
      ),
      
      // Button Themes
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: primaryBlue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            inherit: false,
          ),
          // Отключаем анимацию для предотвращения ошибок lerp
          animationDuration: Duration.zero,
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryBlue,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          side: const BorderSide(color: primaryBlue, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            inherit: false,
          ),
          // Отключаем анимацию для предотвращения ошибок lerp
          animationDuration: Duration.zero,
        ),
      ),
      
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryBlue,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            inherit: false,
          ),
          // Отключаем анимацию для предотвращения ошибок lerp
          animationDuration: Duration.zero,
        ),
      ),
      
      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: neutral50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: neutral300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: neutral300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryBlue, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: error),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: TextStyle(color: neutral400),
      ),
      
      // Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: neutral100,
        selectedColor: primaryBlue.withValues(alpha: 0.1),
        labelStyle: const TextStyle(color: neutral900),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
      ),
      
      // Divider Theme
      dividerTheme: DividerThemeData(
        color: neutral200,
        thickness: 1,
        space: 1,
      ),
      
      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primaryBlue,
        unselectedItemColor: neutral400,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      
      // Text Theme - inherit: false и textBaseline для совместимости с AppTheme, InputDecorator и предотвращения ошибок lerp
      textTheme: const TextTheme(
        displayLarge: TextStyle(inherit: false, fontSize: 57, fontWeight: FontWeight.w700, color: neutral900, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
        displayMedium: TextStyle(inherit: false, fontSize: 45, fontWeight: FontWeight.w700, color: neutral900, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
        displaySmall: TextStyle(inherit: false, fontSize: 36, fontWeight: FontWeight.w600, color: neutral900, textBaseline: TextBaseline.alphabetic),
        headlineLarge: TextStyle(inherit: false, fontSize: 32, fontWeight: FontWeight.w600, color: neutral900, textBaseline: TextBaseline.alphabetic),
        headlineMedium: TextStyle(inherit: false, fontSize: 28, fontWeight: FontWeight.w600, color: neutral900, textBaseline: TextBaseline.alphabetic),
        headlineSmall: TextStyle(inherit: false, fontSize: 24, fontWeight: FontWeight.w600, color: neutral900, textBaseline: TextBaseline.alphabetic),
        titleLarge: TextStyle(inherit: false, fontSize: 22, fontWeight: FontWeight.w600, color: neutral900, textBaseline: TextBaseline.alphabetic),
        titleMedium: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w600, color: neutral900, textBaseline: TextBaseline.alphabetic),
        titleSmall: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: neutral900, textBaseline: TextBaseline.alphabetic),
        bodyLarge: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w400, color: neutral900, height: 1.5, textBaseline: TextBaseline.alphabetic),
        bodyMedium: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w400, color: neutral900, height: 1.5, textBaseline: TextBaseline.alphabetic),
        bodySmall: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w400, color: neutral600, height: 1.4, textBaseline: TextBaseline.alphabetic),
        labelLarge: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: neutral900, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        labelMedium: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w600, color: neutral900, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        labelSmall: TextStyle(inherit: false, fontSize: 11, fontWeight: FontWeight.w600, color: neutral600, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
      ),
      
      // Floating Action Button Theme
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        elevation: 4,
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        shape: CircleBorder(),
      ),
      
      // Snack Bar Theme
      snackBarTheme: SnackBarThemeData(
        backgroundColor: neutral900,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
        elevation: 8,
      ),
      
      // Dialog Theme
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusLarge)),
        titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: neutral900),
        contentTextStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: neutral700),
      ),
    );
  }
  
  // Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      
      colorScheme: const ColorScheme.dark(
        primary: primaryLight,
        primaryContainer: primaryDark,
        secondary: secondaryPurple,
        secondaryContainer: Color(0xFF5B21B6),
        tertiary: secondaryPink,
        error: error,
        surface: neutral800,
        surfaceContainerHighest: neutral700,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.white,
        onSurfaceVariant: neutral300,
        outline: neutral600,
      ),
      
      scaffoldBackgroundColor: neutral900,
      
      // AppBar Theme
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: neutral800,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      
      // Card Theme
      cardTheme: const CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusMedium)),
          side: BorderSide(color: neutral700, width: 1),
        ),
        color: neutral800,
      ),
      
      // Button Themes
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: primaryLight,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            inherit: false,
          ),
          // Отключаем анимацию для предотвращения ошибок lerp
          animationDuration: Duration.zero,
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryLight,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          side: const BorderSide(color: primaryLight, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            inherit: false,
          ),
          // Отключаем анимацию для предотвращения ошибок lerp
          animationDuration: Duration.zero,
        ),
      ),
      
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryLight,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            inherit: false,
          ),
          // Отключаем анимацию для предотвращения ошибок lerp
          animationDuration: Duration.zero,
        ),
      ),
      
      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: neutral800,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: neutral600),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: neutral600),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryLight, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: error),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: TextStyle(color: neutral500),
      ),
      
      // Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: neutral700,
        selectedColor: primaryLight.withValues(alpha: 0.2),
        labelStyle: const TextStyle(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
      ),
      
      // Divider Theme
      dividerTheme: DividerThemeData(
        color: neutral700,
        thickness: 1,
        space: 1,
      ),
      
      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: neutral800,
        selectedItemColor: primaryLight,
        unselectedItemColor: neutral500,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      
      // Text Theme - inherit: false и textBaseline для совместимости с AppTheme, InputDecorator и предотвращения ошибок lerp
      textTheme: const TextTheme(
        displayLarge: TextStyle(inherit: false, fontSize: 57, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
        displayMedium: TextStyle(inherit: false, fontSize: 45, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
        displaySmall: TextStyle(inherit: false, fontSize: 36, fontWeight: FontWeight.w600, color: Colors.white, textBaseline: TextBaseline.alphabetic),
        headlineLarge: TextStyle(inherit: false, fontSize: 32, fontWeight: FontWeight.w600, color: Colors.white, textBaseline: TextBaseline.alphabetic),
        headlineMedium: TextStyle(inherit: false, fontSize: 28, fontWeight: FontWeight.w600, color: Colors.white, textBaseline: TextBaseline.alphabetic),
        headlineSmall: TextStyle(inherit: false, fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white, textBaseline: TextBaseline.alphabetic),
        titleLarge: TextStyle(inherit: false, fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white, textBaseline: TextBaseline.alphabetic),
        titleMedium: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white, textBaseline: TextBaseline.alphabetic),
        titleSmall: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white, textBaseline: TextBaseline.alphabetic),
        bodyLarge: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w400, color: Colors.white, height: 1.5, textBaseline: TextBaseline.alphabetic),
        bodyMedium: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w400, color: Colors.white, height: 1.5, textBaseline: TextBaseline.alphabetic),
        bodySmall: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w400, color: neutral300, height: 1.4, textBaseline: TextBaseline.alphabetic),
        labelLarge: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        labelMedium: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        labelSmall: TextStyle(inherit: false, fontSize: 11, fontWeight: FontWeight.w600, color: neutral400, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
      ),
      
      // Floating Action Button Theme
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        elevation: 4,
        backgroundColor: primaryLight,
        foregroundColor: Colors.white,
        shape: CircleBorder(),
      ),
      
      // Snack Bar Theme
      snackBarTheme: SnackBarThemeData(
        backgroundColor: neutral700,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
        elevation: 8,
      ),
      
      // Dialog Theme
      dialogTheme: DialogThemeData(
        backgroundColor: neutral800,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusLarge)),
        titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white),
        contentTextStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: neutral300),
      ),
    );
  }
}
