import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';
import 'notification_provider.dart';

/// Провайдер для обработки ошибок на экранах с уведомлениями
class ScreenErrorNotifier extends StateNotifier<void> {
  final Ref ref;

  ScreenErrorNotifier(this.ref) : super(null);

  /// Обработать ошибку от сервера и показать уведомление
  void handleServerError(
    dynamic error, {
    String? customMessage,
    bool showNotification = true,
  }) {
    final errorMessage = _extractErrorMessage(error, customMessage);
    AppLogger.e('Server error: $errorMessage', 'ScreenError');

    if (showNotification) {
      ref.read(notificationProvider.notifier).showError(errorMessage);
    }
  }

  /// Обработать успешный ответ
  void handleSuccess(String message) {
    AppLogger.i('Success: $message', 'ScreenError');
    ref.read(notificationProvider.notifier).showSuccess(message);
  }

  /// Обработать ошибку авторизации
  void handleAuthError(dynamic error) {
    final message = _extractAuthErrorMessage(error);
    AppLogger.e('Auth error: $message', 'ScreenError');
    ref.read(notificationProvider.notifier).showError(message);
  }

  /// Обработать ошибку регистрации
  void handleRegistrationError(dynamic error) {
    final message = _extractRegistrationErrorMessage(error);
    AppLogger.e('Registration error: $message', 'ScreenError');
    ref.read(notificationProvider.notifier).showError(message);
  }

  /// Обработать успешную регистрацию
  void handleRegistrationSuccess() {
    ref.read(notificationProvider.notifier).showSuccess(
          '🎉 Регистрация успешна! Добро пожаловать!',
          duration: const Duration(seconds: 4),
        );
  }

  /// Обработать успешный вход
  void handleLoginSuccess(String userName) {
    ref.read(notificationProvider.notifier).showSuccess(
          'Добро пожаловать, $userName!',
          duration: const Duration(seconds: 3),
        );
  }

  /// Обработать ошибку входа
  void handleLoginError(dynamic error) {
    final message = _extractLoginErrorMessage(error);
    AppLogger.e('Login error: $message', 'ScreenError');
    ref.read(notificationProvider.notifier).showError(message);
  }

  /// Обработать сетевую ошибку
  void handleNetworkError({String? customMessage}) {
    final message = customMessage ?? 'Нет подключения к интернету';
    AppLogger.w('Network error: $message', 'ScreenError');
    ref.read(notificationProvider.notifier).showWarning(message);
  }

  /// Обработать ошибку валидации
  void handleValidationError(String message) {
    AppLogger.w('Validation error: $message', 'ScreenError');
    ref.read(notificationProvider.notifier).showWarning(message);
  }

  /// Извлечь сообщение об ошибке из объекта ошибки
  String _extractErrorMessage(dynamic error, String? customMessage) {
    if (customMessage != null) return customMessage;

    final errorStr = error.toString();

    // Проверяем типичные ошибки
    if (errorStr.contains('SocketException') ||
        errorStr.contains('Failed host lookup') ||
        errorStr.contains('Network is unreachable')) {
      return 'Нет подключения к интернету';
    }

    if (errorStr.contains('TimeoutException') || errorStr.contains('timeout')) {
      return 'Превышено время ожидания';
    }

    if (errorStr.contains('Connection refused')) {
      return 'Сервер недоступен';
    }

    if (errorStr.contains('Connection closed')) {
      return 'Соединение прервано';
    }

    if (errorStr.contains('401') || errorStr.contains('Unauthorized')) {
      return 'Требуется авторизация';
    }

    if (errorStr.contains('403') || errorStr.contains('Forbidden')) {
      return 'Доступ запрещён';
    }

    if (errorStr.contains('404') || errorStr.contains('Not Found')) {
      return 'Ресурс не найден';
    }

    if (errorStr.contains('500') || errorStr.contains('Internal Server Error')) {
      return 'Ошибка сервера';
    }

    if (errorStr.contains('502') || errorStr.contains('Bad Gateway')) {
      return 'Сервер временно недоступен';
    }

    if (errorStr.contains('503') || errorStr.contains('Service Unavailable')) {
      return 'Сервис временно недоступен';
    }

    // Пытаемся извлечь сообщение из JSON ошибки
    if (errorStr.contains('"message"')) {
      final regex = RegExp(r'"message"\s*:\s*"([^"]+)"');
      final match = regex.firstMatch(errorStr);
      if (match != null) {
        return match.group(1) ?? 'Произошла ошибка';
      }
    }

    if (errorStr.contains('"error"')) {
      final regex = RegExp(r'"error"\s*:\s*"([^"]+)"');
      final match = regex.firstMatch(errorStr);
      if (match != null) {
        return match.group(1) ?? 'Произошла ошибка';
      }
    }

    // Возвращаем общее сообщение
    return 'Произошла ошибка';
  }

  /// Извлечь сообщение об ошибке авторизации
  String _extractAuthErrorMessage(dynamic error) {
    final errorStr = error.toString().toLowerCase();

    if (errorStr.contains('invalid credentials') ||
        errorStr.contains('wrong password') ||
        errorStr.contains('incorrect password') ||
        errorStr.contains('неверный пароль')) {
      return '❌ Неверный пароль';
    }

    if (errorStr.contains('user not found') ||
        errorStr.contains('account not found') ||
        errorStr.contains('пользователь не найден')) {
      return '❌ Пользователь не найден';
    }

    if (errorStr.contains('account disabled') ||
        errorStr.contains('account locked') ||
        errorStr.contains('аккаунт заблокирован')) {
      return '❌ Аккаунт заблокирован';
    }

    if (errorStr.contains('401')) {
      return '❌ Неверные учётные данные';
    }

    return _extractErrorMessage(error, null);
  }

  /// Извлечь сообщение об ошибке регистрации
  String _extractRegistrationErrorMessage(dynamic error) {
    final errorStr = error.toString().toLowerCase();

    if (errorStr.contains('user already exists') ||
        errorStr.contains('phone already registered') ||
        errorStr.contains('телефон уже зарегистрирован')) {
      return '❌ Этот номер телефона уже зарегистрирован';
    }

    if (errorStr.contains('nickname already taken') ||
        errorStr.contains('username already exists') ||
        errorStr.contains('никнейм занят')) {
      return '❌ Этот никнейм уже занят';
    }

    if (errorStr.contains('invalid phone') ||
        errorStr.contains('неверный формат телефона')) {
      return '❌ Неверный формат номера телефона';
    }

    if (errorStr.contains('password too short') ||
        errorStr.contains('password too weak') ||
        errorStr.contains('слабый пароль')) {
      return '❌ Пароль слишком слабый';
    }

    if (errorStr.contains('400')) {
      return '❌ Неверные данные для регистрации';
    }

    return _extractErrorMessage(error, null);
  }

  /// Извлечь сообщение об ошибке входа
  String _extractLoginErrorMessage(dynamic error) {
    return _extractAuthErrorMessage(error);
  }

  /// Показать информационное уведомление
  void showInfo(String message) {
    ref.read(notificationProvider.notifier).showInfo(message);
  }

  /// Показать предупреждение
  void showWarning(String message) {
    ref.read(notificationProvider.notifier).showWarning(message);
  }
}

/// Глобальный провайдер для обработки ошибок на экранах
final screenErrorProvider =
    StateNotifierProvider<ScreenErrorNotifier, void>((ref) {
  return ScreenErrorNotifier(ref);
});
