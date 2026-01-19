import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:go_router/go_router.dart';
import '../utils/logger.dart';
import '../errors/app_exception.dart';
import '../../presentation/screens/error/http_error_screen.dart';
import '../services/auth_token_manager.dart';
import '../api/auth_api.dart';
import '../api/api_manager.dart';
import '../services/device_id_service.dart';

/// Сервис для обработки ошибок авторизации
class AuthErrorHandler {
  static final AuthErrorHandler _instance = AuthErrorHandler._internal();
  factory AuthErrorHandler() => _instance;
  AuthErrorHandler._internal();

  /// Обработать ошибку авторизации (401)
  /// ✅ ИСПРАВЛЕНО: Добавлена логика с лоадером и fallback на сохраненный токен
  static Future<void> handleAuthError(BuildContext context, {
    required String errorMessage,
    String? errorCode,
    bool shouldShowScreen = true,
    bool useFallbackToken = true, // ✅ НОВОЕ: Использовать fallback токен
  }) async {
    AppLogger.e('Auth error detected: $errorMessage (code: ${errorCode ?? '401'})', 'AuthErrorHandler');
    
    // ✅ НОВОЕ: Попытка использовать сохраненный токен для регистрации нового устройства
    if (useFallbackToken) {
      final fallbackResult = await _tryFallbackAuth(context, errorMessage);
      if (fallbackResult.success) {
        AppLogger.i('✅ Fallback auth successful, continuing with new session', 'AuthErrorHandler');
        return; // Успешно восстановили сессию
      }
    }
    
    if (shouldShowScreen && context.mounted) {
      // Показываем экран ошибки 401 с действиями
      context.push(
        '/error',
        extra: {
          'statusCode': 401,
          'errorMessage': errorMessage,
        },
      );
    }
  }

  /// Проверить является ли ошибка ошибкой авторизации
  static bool isAuthError(dynamic error) {
    if (error is AuthException) {
      return true;
    }
    
    // Проверяем по тексту ошибки
    final errorString = error.toString().toLowerCase();
    return errorString.contains('401') || 
           errorString.contains('unauthorized') ||
           errorString.contains('недопустимый токен') ||
           errorString.contains('token verification failed');
  }

  /// Извлечь код ошибки из исключения
  static String extractErrorCode(dynamic error) {
    if (error is AuthException) {
      return '401';
    }
    
    final errorString = error.toString();
    
    // Пытаемся найти код ошибки в строке
    final codeMatch = RegExp(r'code[:\s]*(\d+)').firstMatch(errorString);
    if (codeMatch != null) {
      return codeMatch.group(1) ?? '401';
    }
    
    return '401';
  }

  /// Извлечь сообщение об ошибке
  static String extractErrorMessage(dynamic error) {
    if (error is AuthException) {
      return error.message;
    }
    
    final errorString = error.toString();
    
    // Ищем сообщение после "message:"
    final messageMatch = RegExp(r'message[:\s]*([^,}]+)').firstMatch(errorString);
    if (messageMatch != null) {
      return messageMatch.group(1)?.trim() ?? 'Token verification failed';
    }
    
    // Если не нашли, возвращаем стандартное сообщение
    if (errorString.contains('401')) {
      return 'Token verification failed';
    }
    
    return errorString;
  }

  /// Обработать HTTP ошибку с показом экрана ошибки
  static Future<void> handleHttpError(
    BuildContext context, {
    required int statusCode,
    String? errorMessage,
    VoidCallback? onRetry,
  }) async {
    AppLogger.e('HTTP error detected: $statusCode - $errorMessage', 'AuthErrorHandler');
    
    if (!context.mounted) return;
    
    AppLogger.i('🚨 Showing error screen: $statusCode', 'AuthErrorHandler');
    
    // Показываем модальный диалог с экраном ошибки
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog.fullscreen(
        child: HttpErrorScreen(
          statusCode: statusCode,
          errorMessage: errorMessage,
          onRetry: onRetry,
        ),
      ),
    );
    
    AppLogger.i('✅ Error screen closed', 'AuthErrorHandler');
  }

  /// Извлечь HTTP код из исключения
  static int? extractStatusCode(dynamic error) {
    if (error is ApiException) {
      return error.statusCode;
    }
    
    final errorString = error.toString();
    
    // Пытаемся найти HTTP код в строке (ищем любое трёхзначное число после status/code)
    final codeMatch = RegExp(r'(?:status|code)[:\s]+(\d{3})').firstMatch(errorString);
    if (codeMatch != null) {
      return int.tryParse(codeMatch.group(1) ?? '');
    }
    
    // Ищем просто "500", "404" и т.д. в тексте
    final simpleMatch = RegExp(r'\b([45]\d{2})\b').firstMatch(errorString);
    if (simpleMatch != null) {
      return int.tryParse(simpleMatch.group(1) ?? '');
    }
    
    return null;
  }

  /// ✅ НОВОЕ: Попытка fallback авторизации с использованием сохраненного токена
  static Future<_FallbackResult> _tryFallbackAuth(BuildContext context, String errorMessage) async {
    try {
      AppLogger.i('🔄 Attempting fallback auth with saved credentials', 'AuthErrorHandler');
      
      // Проверяем наличие сохраненного токена
      final savedToken = authTokenManager.getToken();
      if (savedToken == null || savedToken.isEmpty) {
        AppLogger.w('⚠️ No saved token available for fallback', 'AuthErrorHandler');
        return await _tryCredentialBasedRecovery(context, errorMessage);
      }
      
      // Показываем лоадер
      final loaderContext = await _showAuthLoader(context);
      if (loaderContext == null) {
        return _FallbackResult(success: false, message: 'Failed to show loader');
      }
      
      try {
        // ✅ НОВОЕ: Сначала пытаемся обновить токен
        final tokenRefreshResult = await _attemptTokenRefresh(savedToken);
        if (tokenRefreshResult.success) {
          if (loaderContext.mounted) {
            _hideAuthLoader(loaderContext);
          }
          AppLogger.i('✅ Token refresh successful', 'AuthErrorHandler');
          return _FallbackResult(success: true, message: 'Token refreshed successfully');
        }
        
        // Если обновление токена не сработало, пытаемся восстановить сессию
        final userId = _extractUserIdFromToken(savedToken);
        if (userId == null) {
          AppLogger.e('❌ Cannot extract user_id from saved token', 'AuthErrorHandler');
          if (loaderContext.mounted) {
            _hideAuthLoader(loaderContext);
          }
          if (context.mounted) {
            return await _tryCredentialBasedRecovery(context, errorMessage);
          }
          return _FallbackResult(success: false, message: 'Context not mounted');
        }
        
        AppLogger.i('🔑 Using saved token for user $userId', 'AuthErrorHandler');
        
        // Пытаемся зарегистрировать новое устройство с сохраненным токеном
        final deviceRegistrationResult = await _registerNewDeviceWithSavedToken(
          userId: userId,
          savedToken: savedToken,
          errorMessage: errorMessage,
        );
        
        if (loaderContext.mounted) {
          _hideAuthLoader(loaderContext);
        }
          
        if (deviceRegistrationResult.success) {
          AppLogger.i('✅ Fallback auth successful - new device registered', 'AuthErrorHandler');
          return _FallbackResult(success: true, message: 'Device registered successfully');
        } else {
          AppLogger.e('❌ Fallback auth failed: ${deviceRegistrationResult.message}', 'AuthErrorHandler');
          if (context.mounted) {
            return await _tryCredentialBasedRecovery(context, errorMessage);
          }
          return _FallbackResult(success: false, message: 'Context not mounted');
        }
        
      } catch (e, stackTrace) {
        AppLogger.e('❌ Fallback auth error', 'AuthErrorHandler', e, stackTrace);
        if (loaderContext.mounted) {
          _hideAuthLoader(loaderContext);
        }
        if (context.mounted) {
          return await _tryCredentialBasedRecovery(context, errorMessage);
        }
        return _FallbackResult(success: false, message: 'Context not mounted');
      }
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ Fallback auth failed', 'AuthErrorHandler', e, stackTrace);
      if (context.mounted) {
        return await _tryCredentialBasedRecovery(context, errorMessage);
      }
      return _FallbackResult(success: false, message: 'Context not mounted');
    }
  }

  /// ✅ НОВОЕ: Попытка обновления токена
  static Future<_FallbackResult> _attemptTokenRefresh(String currentToken) async {
    try {
      AppLogger.i('🔄 Attempting token refresh', 'AuthErrorHandler');
      
      final apiManager = ApiManager();
      await apiManager.initialize();
      
      // Извлекаем данные из текущего токена
      final userId = _extractUserIdFromToken(currentToken);
      final deviceId = await DeviceIdService.getDeviceId();
      
      if (userId == null) {
        AppLogger.w('⚠️ Missing data for token refresh', 'AuthErrorHandler');
        return _FallbackResult(success: false, message: 'Missing refresh data');
      }
      
      // Пытаемся обновить токен
      final response = await apiManager.apiCore.post<Map<String, dynamic>>(
        path: '/auth/refresh',
        data: {
          'user_id': userId,
          'device_id': deviceId,
        },
        removeAuth: true,
        maxRetries: 2,
      );
      
      final newToken = response['access_token'] as String?;
      if (newToken != null && newToken.isNotEmpty) {
        await authTokenManager.setToken(newToken);
        AppLogger.i('✅ Token refreshed successfully', 'AuthErrorHandler');
        return _FallbackResult(success: true, message: 'Token refreshed');
      }
      
      return _FallbackResult(success: false, message: 'No new token received');
      
    } catch (e) {
      AppLogger.w('⚠️ Token refresh failed: $e', 'AuthErrorHandler');
      return _FallbackResult(success: false, message: e.toString());
    }
  }

  /// ✅ НОВОЕ: Восстановление на основе сохраненных учетных данных
  static Future<_FallbackResult> _tryCredentialBasedRecovery(BuildContext context, String errorMessage) async {
    try {
      AppLogger.i('🔄 Attempting credential-based recovery', 'AuthErrorHandler');
      
      // Здесь можно добавить логику для автоматического входа с сохраненными учетными данными
      // Пока что возвращаем неуспех, чтобы показать экран входа
      
      return _FallbackResult(success: false, message: 'Manual login required');
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ Credential-based recovery failed', 'AuthErrorHandler', e, stackTrace);
      return _FallbackResult(success: false, message: e.toString());
    }
  }
  
  /// ✅ НОВОЕ: Показать лоадер авторизации
  static Future<BuildContext?> _showAuthLoader(BuildContext context) async {
    try {
      // Создаем модальный диалог с лоадером
      final completer = Completer<BuildContext>();
      
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) {
          completer.complete(dialogContext);
          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Восстановление сессии...',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Проверяем сохраненный токен и регистрируем новое устройство',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      );
      
      return completer.future;
    } catch (e) {
      AppLogger.e('Failed to show auth loader', 'AuthErrorHandler', e);
      return null;
    }
  }
  
  /// ✅ НОВОЕ: Скрыть лоадер авторизации
  static void _hideAuthLoader(BuildContext context) {
    try {
      Navigator.of(context, rootNavigator: true).pop();
    } catch (e) {
      AppLogger.w('Failed to hide auth loader', 'AuthErrorHandler', e);
    }
  }
  
  /// ✅ НОВОЕ: Извлечь user_id из JWT токена
  static String? _extractUserIdFromToken(String token) {
    try {
      // JWT токен состоит из трех частей: header.payload.signature
      final parts = token.split('.');
      if (parts.length != 3) {
        return null;
      }
      
      // Декодируем payload (вторая часть)
      final payload = parts[1];
      // Добавляем padding если нужно
      final padded = payload.length % 4 == 0
          ? payload
          : payload.padRight(payload.length + (4 - payload.length % 4), '=');
      
      final decoded = String.fromCharCodes(
        base64Url.decode(padded),
      );
      
      final payloadMap = jsonDecode(decoded) as Map<String, dynamic>;
      return payloadMap['user_id']?.toString();
    } catch (e) {
      AppLogger.w('Failed to extract user_id from token', 'AuthErrorHandler', e);
      return null;
    }
  }
  
  /// ✅ НОВОЕ: Зарегистрировать новое устройство с сохраненным токеном
  static Future<_FallbackResult> _registerNewDeviceWithSavedToken({
    required String userId,
    required String savedToken,
    required String errorMessage,
  }) async {
    try {
      AppLogger.i('📱 Registering new device for user $userId', 'AuthErrorHandler');
      
      // Создаем API менеджер для прямого доступа к auth API
      final apiManager = ApiManager();
      await apiManager.initialize();
      
      // Создаем запрос на регистрацию устройства
      // Вместо стандартного login, используем специальный endpoint для восстановления сессии
      final response = await apiManager.apiCore.post<Map<String, dynamic>>(
        path: '/auth/restore_session', // ✅ НОВЫЙ endpoint для восстановления сессии
        data: {
          'user_id': userId,
          'saved_token': savedToken,
          'device_info': {
            'platform': 'flutter',
            'version': '1.0.0',
            'device_id': await DeviceIdService.getDeviceId(), // ✅ ИСПРАВЛЕНО: Используем единый DeviceIdService
          },
          'error_context': errorMessage,
        },
        removeAuth: true, // Не добавляем Authorization header
        maxRetries: 3,
      );
      
      // Если успешно, обновляем токен
      if (response['success'] == true && response['token'] != null) {
        final newToken = response['token'] as String;
        await authTokenManager.setToken(newToken);
        
        AppLogger.i('✅ New device registered and token updated', 'AuthErrorHandler');
        return _FallbackResult(success: true, message: 'Session restored');
      } else {
        AppLogger.e('❌ Failed to register new device: ${response['message']}', 'AuthErrorHandler');
        return _FallbackResult(success: false, message: response['message'] ?? 'Registration failed');
      }
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ Device registration failed', 'AuthErrorHandler', e, stackTrace);
      
      // Если специальный endpoint не работает, пробуем стандартный login с savedToken
      if (e.toString().contains('404')) {
        return await _tryStandardLoginWithSavedToken(userId, savedToken);
      }
      
      return _FallbackResult(success: false, message: e.toString());
    }
  }
  
  /// ✅ НОВОЕ: Попытка стандартного login с savedToken
  static Future<_FallbackResult> _tryStandardLoginWithSavedToken(
    String userId,
    String savedToken
  ) async {
    try {
      AppLogger.i('🔄 Trying standard login with saved token', 'AuthErrorHandler');
      
      final apiManager = ApiManager();
      await apiManager.initialize();
      final authApi = AuthApi(apiManager.apiCore);
      
      // Пытаемся выполнить login с savedToken
      final loginRequest = LoginRequest(
        identifier: userId,
        password: '', // Пустой пароль для token-based auth
        deviceId: await DeviceIdService.getDeviceId(), // ✅ ИСПРАВЛЕНО: Используем единый DeviceIdService
        deviceToken: await DeviceIdService.getDeviceId(), // ✅ ИСПРАВЛЕНО: Используем единый DeviceIdService
      );
      
      // Устанавливаем savedToken как временный auth header
      apiManager.apiCore.setAuthToken(savedToken);
      
      try {
        final response = await authApi.login(
          request: loginRequest,
          onStatusChanged: (status) => AppLogger.d('Login status: $status', 'AuthErrorHandler'),
        );
        
        // Если успешно, обновляем токен
        await authTokenManager.setToken(response.accessToken);
        AppLogger.i('✅ Standard login with saved token successful', 'AuthErrorHandler');
        return _FallbackResult(success: true, message: 'Session restored via standard login');
            } catch (e) {
        AppLogger.w('Standard login with saved token failed: $e', 'AuthErrorHandler');
      }
      
      // Если стандартный login не сработал, пробуем специальный endpoint для восстановления
      try {
        AppLogger.i('🔄 Trying restore_session endpoint', 'AuthErrorHandler');
        
        final restoreResponse = await apiManager.apiCore.post<Map<String, dynamic>>(
          path: '/auth/restore_session',
          data: {
            'user_id': userId,
            'saved_token': savedToken,
            'device_info': {
              'platform': 'flutter',
              'version': '1.0.0',
              'device_id': await DeviceIdService.getDeviceId(), // ✅ ИСПРАВЛЕНО: Используем единый DeviceIdService
            },
            'error_context': 'Standard login fallback attempt',
          },
          removeAuth: true, // Не добавляем Authorization header
          maxRetries: 3,
        );
        
        if (restoreResponse['success'] == true && restoreResponse['token'] != null) {
          final newToken = restoreResponse['token'] as String;
          await authTokenManager.setToken(newToken);
          
          AppLogger.i('✅ Session restored via restore_session endpoint', 'AuthErrorHandler');
          return _FallbackResult(success: true, message: 'Session restored via restore_session');
        }
      } catch (e) {
        AppLogger.w('restore_session endpoint failed: $e', 'AuthErrorHandler');
      }
      
      return _FallbackResult(success: false, message: 'Standard login failed');
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ Standard login with saved token failed', 'AuthErrorHandler', e, stackTrace);
      return _FallbackResult(success: false, message: e.toString());
    }
  }
  
}

/// ✅ НОВОЕ: Результат fallback авторизации
class _FallbackResult {
  final bool success;
  final String message;
  
  _FallbackResult({required this.success, required this.message});
}
