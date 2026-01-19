import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/logger.dart';

/// Состояние темы приложения
class ThemeState {
  final ThemeMode themeMode;
  final String accentColor;
  final bool amoledTheme;
  final String colorScheme; // 'default' или 'purpleGradient'
  final bool compactView; // Компактный вид интерфейса
  final bool animationsEnabled; // Включены ли анимации

  const ThemeState({
    this.themeMode = ThemeMode.system,
    this.accentColor = 'blue',
    this.amoledTheme = false,
    this.colorScheme = 'default',
    this.compactView = false,
    this.animationsEnabled = true,
  });

  ThemeState copyWith({
    ThemeMode? themeMode,
    String? accentColor,
    bool? amoledTheme,
    String? colorScheme,
    bool? compactView,
    bool? animationsEnabled,
  }) {
    return ThemeState(
      themeMode: themeMode ?? this.themeMode,
      accentColor: accentColor ?? this.accentColor,
      amoledTheme: amoledTheme ?? this.amoledTheme,
      colorScheme: colorScheme ?? this.colorScheme,
      compactView: compactView ?? this.compactView,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
    );
  }
}

/// Провайдер управления темой
class ThemeNotifier extends StateNotifier<ThemeState> {
  ThemeNotifier() : super(const ThemeState()) {
    _loadSettings();
  }

  /// Загрузить сохраненные настройки темы
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final themeModeString = prefs.getString('theme_mode') ?? 'system';
      final accentColor = prefs.getString('accent_color') ?? 'blue';
      final amoledTheme = prefs.getBool('amoled_theme') ?? false;
      final colorScheme = prefs.getString('color_scheme') ?? 'default';
      final compactView = prefs.getBool('compact_view') ?? false;
      final animationsEnabled = prefs.getBool('animations_enabled') ?? true;

      final themeMode = _parseThemeMode(themeModeString);

      state = ThemeState(
        themeMode: themeMode,
        accentColor: accentColor,
        amoledTheme: amoledTheme,
        colorScheme: colorScheme,
        compactView: compactView,
        animationsEnabled: animationsEnabled,
      );

      AppLogger.i('Theme settings loaded: mode=$themeModeString, color=$accentColor, amoled=$amoledTheme, scheme=$colorScheme, compact=$compactView, animations=$animationsEnabled', 'Theme');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load theme settings', 'Theme', e, stackTrace);
    }
  }

  /// Установить режим темы
  Future<void> setThemeMode(ThemeMode mode) async {
    try {
      state = state.copyWith(themeMode: mode);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('theme_mode', _themeModeToString(mode));
      
      AppLogger.i('Theme mode changed: ${_themeModeToString(mode)}', 'Theme');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set theme mode', 'Theme', e, stackTrace);
    }
  }

  /// Установить акцентный цвет
  Future<void> setAccentColor(String color) async {
    try {
      state = state.copyWith(accentColor: color);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('accent_color', color);
      
      AppLogger.i('Accent color changed: $color', 'Theme');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set accent color', 'Theme', e, stackTrace);
    }
  }

  /// Включить/выключить AMOLED тему
  Future<void> setAmoledTheme(bool enabled) async {
    try {
      state = state.copyWith(amoledTheme: enabled);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('amoled_theme', enabled);
      
      AppLogger.i('AMOLED theme: $enabled', 'Theme');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set AMOLED theme', 'Theme', e, stackTrace);
    }
  }

  /// Установить цветовую схему (default или purpleGradient)
  Future<void> setColorScheme(String scheme) async {
    try {
      AppLogger.i('Setting color scheme to: $scheme (current: ${state.colorScheme})', 'Theme');
      state = state.copyWith(colorScheme: scheme);
      AppLogger.i('State updated to: ${state.colorScheme}', 'Theme');
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('color_scheme', scheme);
      AppLogger.i('Saved to SharedPreferences: $scheme', 'Theme');
      
      AppLogger.i('Color scheme changed: $scheme', 'Theme');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set color scheme', 'Theme', e, stackTrace);
    }
  }

  /// Включить/выключить компактный вид
  Future<void> setCompactView(bool enabled) async {
    try {
      state = state.copyWith(compactView: enabled);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('compact_view', enabled);
      
      AppLogger.i('Compact view: $enabled', 'Theme');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set compact view', 'Theme', e, stackTrace);
    }
  }

  /// Включить/выключить анимации
  Future<void> setAnimationsEnabled(bool enabled) async {
    try {
      state = state.copyWith(animationsEnabled: enabled);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('animations_enabled', enabled);
      
      AppLogger.i('Animations enabled: $enabled', 'Theme');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set animations enabled', 'Theme', e, stackTrace);
    }
  }

  /// Преобразовать строку в ThemeMode
  ThemeMode _parseThemeMode(String mode) {
    switch (mode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  /// Преобразовать ThemeMode в строку
  String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      default:
        return 'system';
    }
  }
}

/// Провайдер темы
final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeState>((ref) {
  return ThemeNotifier();
});
