import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

/// Темы приложения
class AppTheme {
  // Light Theme
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.lightSurface,
          error: AppColors.error,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: AppColors.lightOnSurface,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: AppColors.lightBackground,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
          backgroundColor: AppColors.lightBackground,
          foregroundColor: AppColors.lightOnBackground,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.lightOnBackground,
          ),
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: AppColors.lightSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            side: BorderSide(color: AppColors.lightDivider, width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.lightSurfaceVariant,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.error, width: 1),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            elevation: 0,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: const BorderSide(color: AppColors.primary, width: 2),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              inherit: false,
            ),
            // Отключаем анимацию для предотвращения ошибок lerp
            animationDuration: Duration.zero,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          elevation: 4,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
        ),
        dividerTheme: const DividerThemeData(
          color: AppColors.lightDivider,
          thickness: 1,
          space: 1,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.lightBackground,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.lightOnSurface,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
        ),
        tabBarTheme: const TabBarThemeData(
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.lightOnSurface,
          indicatorColor: AppColors.primary,
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем textTheme с inherit: false и textBaseline для совместимости с FlyerTheme и InputDecorator
        textTheme: const TextTheme(
          displayLarge: TextStyle(inherit: false, fontSize: 57, fontWeight: FontWeight.w700, color: AppColors.lightOnBackground, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displayMedium: TextStyle(inherit: false, fontSize: 45, fontWeight: FontWeight.w700, color: AppColors.lightOnBackground, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displaySmall: TextStyle(inherit: false, fontSize: 36, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineLarge: TextStyle(inherit: false, fontSize: 32, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineMedium: TextStyle(inherit: false, fontSize: 28, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineSmall: TextStyle(inherit: false, fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          titleLarge: TextStyle(inherit: false, fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          titleMedium: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          titleSmall: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          bodyLarge: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.lightOnBackground, height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodyMedium: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.lightOnBackground, height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodySmall: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.lightOnSurface, height: 1.4, textBaseline: TextBaseline.alphabetic),
          labelLarge: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelMedium: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelSmall: TextStyle(inherit: false, fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.lightOnSurface, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        ),
      );

  // Dark Theme
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primaryLight,
          secondary: AppColors.secondaryLight,
          surface: AppColors.darkSurface,
          error: AppColors.error,
          onPrimary: Colors.black,
          onSecondary: Colors.black,
          onSurface: AppColors.darkOnSurface,
          onError: Colors.black,
        ),
        scaffoldBackgroundColor: AppColors.darkBackground,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
          backgroundColor: AppColors.darkBackground,
          foregroundColor: AppColors.darkOnBackground,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.darkOnBackground,
          ),
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: AppColors.darkSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            side: BorderSide(color: AppColors.darkDivider, width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.darkSurfaceVariant,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primaryLight, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.error, width: 1),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: AppColors.primaryLight,
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            elevation: 0,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: const BorderSide(color: AppColors.primaryLight, width: 2),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryLight,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              inherit: false,
            ),
            // Отключаем анимацию для предотвращения ошибок lerp
            animationDuration: Duration.zero,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          elevation: 4,
          backgroundColor: AppColors.primaryLight,
          foregroundColor: Colors.black,
        ),
        dividerTheme: const DividerThemeData(
          color: AppColors.darkDivider,
          thickness: 1,
          space: 1,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.darkSurface,
          selectedItemColor: AppColors.primaryLight,
          unselectedItemColor: AppColors.darkOnSurface,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
        ),
        tabBarTheme: const TabBarThemeData(
          labelColor: AppColors.primaryLight,
          unselectedLabelColor: AppColors.darkOnSurface,
          indicatorColor: AppColors.primaryLight,
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем textTheme с inherit: false и textBaseline для совместимости с FlyerTheme и InputDecorator
        textTheme: const TextTheme(
          displayLarge: TextStyle(inherit: false, fontSize: 57, fontWeight: FontWeight.w700, color: AppColors.darkOnBackground, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displayMedium: TextStyle(inherit: false, fontSize: 45, fontWeight: FontWeight.w700, color: AppColors.darkOnBackground, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displaySmall: TextStyle(inherit: false, fontSize: 36, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineLarge: TextStyle(inherit: false, fontSize: 32, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineMedium: TextStyle(inherit: false, fontSize: 28, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineSmall: TextStyle(inherit: false, fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          titleLarge: TextStyle(inherit: false, fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          titleMedium: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          titleSmall: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          bodyLarge: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.darkOnBackground, height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodyMedium: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.darkOnBackground, height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodySmall: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.darkOnSurface, height: 1.4, textBaseline: TextBaseline.alphabetic),
          labelLarge: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelMedium: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelSmall: TextStyle(inherit: false, fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.darkOnSurface, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        ),
      );

  /// 🟣 Just Purple Like Theme - Светлая версия
  static ThemeData get purpleGradientLight => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.lightSurface,
          error: AppColors.error,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: AppColors.lightOnSurface,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: AppColors.lightBackground,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
          backgroundColor: AppColors.lightBackground,
          foregroundColor: AppColors.lightOnBackground,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.lightOnBackground,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return Colors.grey[300];
              }
              return AppColors.primary;
            }),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            // Отключаем анимацию для предотвращения ошибок lerp
            animationDuration: Duration.zero,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем inputDecorationTheme для TextFormField
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.lightSurfaceVariant,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.error, width: 1),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем textTheme с inherit: false и textBaseline для совместимости с FlyerTheme и InputDecorator
        textTheme: const TextTheme(
          displayLarge: TextStyle(inherit: false, fontSize: 57, fontWeight: FontWeight.w700, color: AppColors.lightOnBackground, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displayMedium: TextStyle(inherit: false, fontSize: 45, fontWeight: FontWeight.w700, color: AppColors.lightOnBackground, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displaySmall: TextStyle(inherit: false, fontSize: 36, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineLarge: TextStyle(inherit: false, fontSize: 32, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineMedium: TextStyle(inherit: false, fontSize: 28, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineSmall: TextStyle(inherit: false, fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          titleLarge: TextStyle(inherit: false, fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          titleMedium: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          titleSmall: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, textBaseline: TextBaseline.alphabetic),
          bodyLarge: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.lightOnBackground, height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodyMedium: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.lightOnBackground, height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodySmall: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.lightOnSurface, height: 1.4, textBaseline: TextBaseline.alphabetic),
          labelLarge: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelMedium: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.lightOnBackground, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelSmall: TextStyle(inherit: false, fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.lightOnSurface, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        ),
      );

  /// 🟣 Just Purple Like Theme - Тёмная версия
  static ThemeData get purpleGradientDark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.darkSurface,
          error: AppColors.error,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: AppColors.darkOnSurface,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: AppColors.darkBackground,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
          backgroundColor: AppColors.darkBackground,
          foregroundColor: AppColors.darkOnBackground,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.darkOnBackground,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return Colors.grey[700];
              }
              return AppColors.primary;
            }),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            // Отключаем анимацию для предотвращения ошибок lerp
            animationDuration: Duration.zero,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем inputDecorationTheme для TextFormField
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.darkSurfaceVariant,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.error, width: 1),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем textTheme с inherit: false и textBaseline для совместимости с FlyerTheme и InputDecorator
        textTheme: const TextTheme(
          displayLarge: TextStyle(inherit: false, fontSize: 57, fontWeight: FontWeight.w700, color: AppColors.darkOnBackground, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displayMedium: TextStyle(inherit: false, fontSize: 45, fontWeight: FontWeight.w700, color: AppColors.darkOnBackground, letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displaySmall: TextStyle(inherit: false, fontSize: 36, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineLarge: TextStyle(inherit: false, fontSize: 32, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineMedium: TextStyle(inherit: false, fontSize: 28, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          headlineSmall: TextStyle(inherit: false, fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          titleLarge: TextStyle(inherit: false, fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          titleMedium: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          titleSmall: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, textBaseline: TextBaseline.alphabetic),
          bodyLarge: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.darkOnBackground, height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodyMedium: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.darkOnBackground, height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodySmall: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.darkOnSurface, height: 1.4, textBaseline: TextBaseline.alphabetic),
          labelLarge: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelMedium: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkOnBackground, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelSmall: TextStyle(inherit: false, fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.darkOnSurface, letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        ),
      );

  /// ⚫ AMOLED Dark Theme - Истинно чёрный фон для OLED экранов
  static ThemeData get amoledDark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: Color(0xFF000000), // Истинно чёрный
          error: AppColors.error,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: Color(0xFFFFFFFF), // Белый текст
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: Color(0xFF000000), // Истинно чёрный
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
          backgroundColor: Color(0xFF000000), // Истинно чёрный
          foregroundColor: Color(0xFFFFFFFF),
          systemOverlayStyle: SystemUiOverlayStyle.light,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Color(0xFFFFFFFF),
          ),
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: Color(0xFF0A0A0A), // Очень тёмный серый
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            side: BorderSide(color: Color(0xFF1A1A1A), width: 1),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return Colors.grey[800];
              }
              return AppColors.primary;
            }),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            // Отключаем анимацию для предотвращения ошибок lerp
            animationDuration: Duration.zero,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем inputDecorationTheme для TextFormField
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF0A0A0A),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF1A1A1A), width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.error, width: 1),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем textTheme с inherit: false и textBaseline для совместимости с FlyerTheme и InputDecorator
        textTheme: const TextTheme(
          displayLarge: TextStyle(inherit: false, fontSize: 57, fontWeight: FontWeight.w700, color: Color(0xFFFFFFFF), letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displayMedium: TextStyle(inherit: false, fontSize: 45, fontWeight: FontWeight.w700, color: Color(0xFFFFFFFF), letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displaySmall: TextStyle(inherit: false, fontSize: 36, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          headlineLarge: TextStyle(inherit: false, fontSize: 32, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          headlineMedium: TextStyle(inherit: false, fontSize: 28, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          headlineSmall: TextStyle(inherit: false, fontSize: 24, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          titleLarge: TextStyle(inherit: false, fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          titleMedium: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          titleSmall: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          bodyLarge: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w400, color: Color(0xFFFFFFFF), height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodyMedium: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFFFFFFFF), height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodySmall: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFFBBBBBB), height: 1.4, textBaseline: TextBaseline.alphabetic),
          labelLarge: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelMedium: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelSmall: TextStyle(inherit: false, fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFBBBBBB), letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        ),
      );

  /// ⚫ AMOLED Dark Theme с Purple Gradient
  static ThemeData get amoledPurpleDark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF9D4EDD), // Фиолетовый
          secondary: Color(0xFFB565D8), // Светлый фиолетовый
          surface: Color(0xFF000000), // Истинно чёрный
          error: AppColors.error,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: Color(0xFFFFFFFF), // Белый текст
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: Color(0xFF000000), // Истинно чёрный
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
          backgroundColor: Color(0xFF000000), // Истинно чёрный
          foregroundColor: Color(0xFFFFFFFF),
          systemOverlayStyle: SystemUiOverlayStyle.light,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Color(0xFFFFFFFF),
          ),
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: Color(0xFF0A0A0A), // Очень тёмный серый
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            side: BorderSide(color: Color(0xFF1A1A1A), width: 1),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF9D4EDD),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return Colors.grey[800];
              }
              return const Color(0xFF9D4EDD);
            }),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF9D4EDD),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF9D4EDD),
            side: const BorderSide(color: Color(0xFF9D4EDD)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF9D4EDD),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            // Отключаем анимацию для предотвращения ошибок lerp
            animationDuration: Duration.zero,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF9D4EDD),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем inputDecorationTheme для TextFormField
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF0A0A0A),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF1A1A1A), width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF9D4EDD), width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.error, width: 1),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        // ✅ КРИТИЧЕСКОЕ: Добавляем textTheme с inherit: false и textBaseline для совместимости с FlyerTheme и InputDecorator
        textTheme: const TextTheme(
          displayLarge: TextStyle(inherit: false, fontSize: 57, fontWeight: FontWeight.w700, color: Color(0xFFFFFFFF), letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displayMedium: TextStyle(inherit: false, fontSize: 45, fontWeight: FontWeight.w700, color: Color(0xFFFFFFFF), letterSpacing: -0.5, textBaseline: TextBaseline.alphabetic),
          displaySmall: TextStyle(inherit: false, fontSize: 36, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          headlineLarge: TextStyle(inherit: false, fontSize: 32, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          headlineMedium: TextStyle(inherit: false, fontSize: 28, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          headlineSmall: TextStyle(inherit: false, fontSize: 24, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          titleLarge: TextStyle(inherit: false, fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          titleMedium: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          titleSmall: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), textBaseline: TextBaseline.alphabetic),
          bodyLarge: TextStyle(inherit: false, fontSize: 16, fontWeight: FontWeight.w400, color: Color(0xFFFFFFFF), height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodyMedium: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFFFFFFFF), height: 1.5, textBaseline: TextBaseline.alphabetic),
          bodySmall: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFFBBBBBB), height: 1.4, textBaseline: TextBaseline.alphabetic),
          labelLarge: TextStyle(inherit: false, fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelMedium: TextStyle(inherit: false, fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF), letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
          labelSmall: TextStyle(inherit: false, fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFBBBBBB), letterSpacing: 0.1, textBaseline: TextBaseline.alphabetic),
        ),
      );
}
