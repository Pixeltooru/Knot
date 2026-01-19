import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/auth_provider.dart';
import '../../../../core/errors/app_exception.dart';
import 'auth_ui_service.dart';

/// Сервис для управления логикой авторизации
class AuthLogicService {
  // ============ ЛОГИН =============

  /// Выполняет вход пользователя
  static Future<bool> login({
    required BuildContext context,
    required WidgetRef ref,
    required String identifier,
    required String password,
  }) async {
    try {
      await ref.read(authProvider.notifier).login(
        identifier: identifier,
        password: password,
        context: context,
      );

      if (context.mounted) {
        AuthUIService.showSuccessSnackBar(
          context,
          message: '✅ Вход выполнен успешно!',
        );
        context.go('/home');
        return true;
      }
    } catch (e) {
      if (context.mounted) {
        _handleAuthError(context, e, 'Ошибка входа');
      }
    }
    return false;
  }

  /// Пытается войти с сохраненными данными
  static Future<bool> autoLogin({
    required BuildContext context,
    required WidgetRef ref,
  }) async {
    try {
      final success = await ref.read(authProvider.notifier).tryAutoLogin(ref);

      if (success && context.mounted) {
        AuthUIService.showSuccessSnackBar(
          context,
          message: '✅ Вход выполнен успешно!',
        );
        context.go('/home');
        return true;
      } else if (context.mounted) {
        AuthUIService.showErrorSnackBar(
          context,
          message: '❌ Не удалось войти с сохраненными данными. Введите данные вручную.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        AuthUIService.showErrorSnackBar(
          context,
          message: '❌ Ошибка входа: $e',
        );
      }
    }
    return false;
  }

  // ============ РЕГИСТРАЦИЯ =============

  /// Выполняет регистрацию пользователя
  static Future<bool> register({
    required BuildContext context,
    required WidgetRef ref,
    required String phone,
    required String password,
    required String name,
    required String nickname,
  }) async {
    try {
      await ref.read(authProvider.notifier).register(
        phone: phone,
        password: password,
        name: name,
        nickname: nickname,
        context: context,
      );

      if (context.mounted) {
        AuthUIService.showSuccessSnackBar(
          context,
          message: '✅ Регистрация успешна!',
        );
        context.go('/home');
        return true;
      }
    } catch (e) {
      if (context.mounted) {
        _handleAuthError(context, e, 'Ошибка регистрации');
      }
    }
    return false;
  }

  // ============ СЕССИЯ =============

  /// Проверяет состояние сессии
  static Future<void> checkSessionState({
    required BuildContext context,
    required WidgetRef ref,
    required VoidCallback onSessionExpired,
  }) async {
    if (!context.mounted) return;

    final authState = ref.read(authProvider);

    if (authState.error == 'session_expired' && !authState.isSessionValid) {
      onSessionExpired();
    }
  }

  /// Обрабатывает истекшую сессию
  static Future<void> handleSessionExpired({
    required BuildContext context,
    required WidgetRef ref,
    required VoidCallback onManualLogin,
    required VoidCallback onAutoLogin,
  }) async {
    if (!context.mounted) return;

    final shouldAutoLogin = await AuthUIService.showSessionExpiredDialog(context);

    if (context.mounted) {
      if (shouldAutoLogin) {
        onAutoLogin();
      } else {
        ref.read(authProvider.notifier).clearError();
        onManualLogin();
      }
    }
  }

  // ============ ОБРАБОТКА ОШИБОК =============

  /// Обрабатывает ошибки авторизации
  static void _handleAuthError(
    BuildContext context,
    dynamic error,
    String title,
  ) {
    if (error is AppException) {
      AuthUIService.showErrorDialog(
        context,
        title: title,
        message: error.message,
        technicalDetails: error.originalError?.toString(),
      );
    } else {
      AuthUIService.showErrorDialog(
        context,
        title: title,
        message: 'Произошла непредвиденная ошибка',
        technicalDetails: error.toString(),
      );
    }
  }

  /// Получает сообщение об ошибке для пользователя
  static String getErrorMessage(dynamic error) {
    if (error is AppException) {
      return error.message;
    }
    return error.toString();
  }
}
