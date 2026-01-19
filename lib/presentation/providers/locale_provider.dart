import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Провайдер для управления локалью приложения
class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale('en')) {
    _loadLocale();
  }

  static const String _localeKey = 'app_locale';

  /// Загрузить сохраненную локаль
  Future<void> _loadLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localeCode = prefs.getString(_localeKey);
      if (localeCode != null) {
        state = Locale(localeCode);
      }
    } catch (e) {
      // Используем локаль по умолчанию
    }
  }

  /// Установить локаль
  Future<void> setLocale(Locale locale) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localeKey, locale.languageCode);
      state = locale;
    } catch (e) {
      // Игнорируем ошибку
    }
  }

  /// Переключить между английским и русским
  Future<void> toggleLocale() async {
    final newLocale = state.languageCode == 'en' 
        ? const Locale('ru') 
        : const Locale('en');
    await setLocale(newLocale);
  }
}

/// Провайдер локали
final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>(
  (ref) => LocaleNotifier(),
);

/// Поддерживаемые локали
const List<Locale> supportedLocales = [
  Locale('en'),
  Locale('ru'),
];
