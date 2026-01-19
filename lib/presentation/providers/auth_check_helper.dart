import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:knot/core/utils/logger.dart';
import 'package:knot/data/remote/api_service.dart';
import 'package:knot/domain/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';


/// ✅ КРИТИЧЕСКОЕ: Результат проверки авторизации
class AuthCheckResult {
  final bool isAuthenticated;
  final String? userId;
  final bool isAccountBlocked;
  final String? blockReason;
  final DateTime? blockedUntil;
  final bool requiresAppUpdate;
  final String? requiredAppVersion;
  final String? error;
  final int retryAttempt;
  final bool shouldRetry;

  AuthCheckResult({
    required this.isAuthenticated,
    this.userId,
    this.isAccountBlocked = false,
    this.blockReason,
    this.blockedUntil,
    this.requiresAppUpdate = false,
    this.requiredAppVersion,
    this.error,
    this.retryAttempt = 0,
    this.shouldRetry = false,
  });

  /// Определить какой экран показывать
  String getScreenToShow() {
    if (requiresAppUpdate) return 'app-update-required';
    if (isAccountBlocked) return 'account-blocked';
    if (isAuthenticated) return 'home';
    return 'login';
  }
}

/// ✅ ВСПОМОГАТЕЛЬНЫЙ КЛАСС ДЛЯ ПРОВЕРКИ АВТОРИЗАЦИИ
/// Обеспечивает надежную проверку авторизации со всеми этапами и retry логикой
class AuthCheckHelper {
  final ApiService _apiService;
  final StorageServiceExtended _storage;

  static const int maxRetries = 3;
  static const Duration apiTimeout = Duration(seconds: 10);

  AuthCheckHelper(this._apiService, this._storage);

  /// ✅ ГЛАВНЫЙ МЕТОД: Полная проверка авторизации
  /// Проверяет: токен, сессию, статус аккаунта, версию приложения
  Future<AuthCheckResult> checkAuthStatus() async {

    try {
      // ========== ЭТАП 1: Загрузка сохраненных данных ==========
      final token = await _storage.getAuthToken();
      final userId = await _storage.getUserId();
      final sessionId = await _storage.getSessionId();

      AppLogger.d('📱 [AUTH CHECK] Loaded data: token=${token?.isNotEmpty}, userId=$userId, sessionId=$sessionId', 'AuthCheckHelper');

      // Нет сохраненной сессии - требуется логин
      if (token == null || userId == null) {
        AppLogger.i('👤 [AUTH CHECK] No saved session - user not authenticated', 'AuthCheckHelper');
        return AuthCheckResult(isAuthenticated: false);
      }

      // ========== ЭТАП 2: Валидация токена с retry логикой ==========
      AppLogger.d('🔄 [AUTH CHECK] Validating token on server...', 'AuthCheckHelper');
      final tokenValid = await _validateTokenWithRetry(token);

      if (!tokenValid) {
        AppLogger.w('⚠️ [AUTH CHECK] Token validation failed - requiring re-login', 'AuthCheckHelper');
        return AuthCheckResult(
          isAuthenticated: false,
          error: 'Session expired - please login again',
        );
      }

      AppLogger.i('✅ [AUTH CHECK] Token is valid', 'AuthCheckHelper');

      // ========== ЭТАП 3: Проверка статуса аккаунта (блокировка) ==========
      AppLogger.d('🔎 [AUTH CHECK] Checking account status...', 'AuthCheckHelper');
      final accountStatus = await _checkAccountStatus(token);

      if (accountStatus['isBlocked'] == true) {
        AppLogger.e('🚫 [AUTH CHECK] Account is blocked', 'AuthCheckHelper');
        return AuthCheckResult(
          isAuthenticated: true,
          userId: userId,
          isAccountBlocked: true,
          blockReason: accountStatus['reason'] as String?,
          blockedUntil: accountStatus['blockedUntil'] as DateTime?,
        );
      }

      // ========== ЭТАП 4: Проверка версии приложения ==========
      AppLogger.d('📦 [AUTH CHECK] Checking app version compatibility...', 'AuthCheckHelper');
      final versionCheck = await _checkAppVersion();

      if (versionCheck['requiresUpdate'] == true) {
        AppLogger.w('⚠️ [AUTH CHECK] App update required', 'AuthCheckHelper');
        return AuthCheckResult(
          isAuthenticated: true,
          userId: userId,
          requiresAppUpdate: true,
          requiredAppVersion: versionCheck['requiredVersion'] as String?,
        );
      }

      // ========== ВСЕ ПРОВЕРКИ УСПЕШНЫ ==========
      AppLogger.i('✅ [AUTH CHECK] All checks passed - user authenticated', 'AuthCheckHelper');
      return AuthCheckResult(
        isAuthenticated: true,
        userId: userId,
      );
    } catch (e) {
      AppLogger.e('❌ [AUTH CHECK] Auth check failed', 'AuthCheckHelper', e);
      return AuthCheckResult(
        isAuthenticated: false,
        error: e.toString(),
        shouldRetry: true,
      );
    }
  }

  /// ✅ ВАЛИДАЦИЯ ТОКЕНА С RETRY ЛОГИКОЙ
  /// Retry при сетевых ошибках, но НЕ при 401 (токен просто истек)
  Future<bool> _validateTokenWithRetry(String token) async {
    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        AppLogger.d('🔄 [TOKEN] Validating token (attempt ${attempt + 1}/$maxRetries)...', 'AuthCheckHelper');

        // Устанавливаем токен в headers
        _apiService.dio.options.headers['Authorization'] = 'Bearer $token';

        // Проверяем токен на сервере
        final response = await _apiService.dio.get(
          '/session/validate',
        ).timeout(
          apiTimeout,
          onTimeout: () => throw TimeoutException('Token validation timeout'),
        );

        final isValid = response.data['valid'] == true;

        if (isValid) {
          AppLogger.i('✅ [TOKEN] Token is valid', 'AuthCheckHelper');
          return true;
        } else {
          AppLogger.w('⚠️ [TOKEN] Server indicates token is invalid', 'AuthCheckHelper');
          return false;
        }
      } on DioException catch (e) {
        if (e.response?.statusCode == 401) {
          // 401 = токен истек, не нужно retry
          return false;
        }

        if (attempt < maxRetries - 1) {
          // Retry для других типов ошибок (сетевые, timeout, 5xx)
          final delay = _getRetryDelay(attempt);
          AppLogger.w('⚠️ [TOKEN] Validation error (${e.response?.statusCode}), retrying in ${delay.inMilliseconds}ms...', 'AuthCheckHelper');
          await Future.delayed(delay);
        } else {
          AppLogger.e('❌ [TOKEN] Validation failed after $maxRetries attempts: ${e.response?.statusCode}', 'AuthCheckHelper');
          return false;
        }
      } on TimeoutException catch (e) {
        if (attempt < maxRetries - 1) {
          final delay = _getRetryDelay(attempt);
          AppLogger.w('⏱️ [TOKEN] Timeout, retrying in ${delay.inMilliseconds}ms...', 'AuthCheckHelper');
          await Future.delayed(delay);
        } else {
          AppLogger.e('❌ [TOKEN] Timeout after $maxRetries attempts', 'AuthCheckHelper', e);
          return false;
        }
      } catch (e) {
        if (attempt < maxRetries - 1) {
          final delay = _getRetryDelay(attempt);
          AppLogger.w('⚠️ [TOKEN] Validation error, retrying in ${delay.inMilliseconds}ms...', 'AuthCheckHelper');
          await Future.delayed(delay);
        } else {
          AppLogger.e('❌ [TOKEN] Validation failed after $maxRetries attempts', 'AuthCheckHelper', e);
          return false;
        }
      }
    }

    return false;
  }

  /// ✅ ПРОВЕРКА СТАТУСА АККАУНТА (БЛОКИРОВКА)
  Future<Map<String, dynamic>> _checkAccountStatus(String token) async {
    try {
      AppLogger.d('🔎 Checking account status on server...', 'AuthCheckHelper');

      _apiService.dio.options.headers['Authorization'] = 'Bearer $token';

      final response = await _apiService.dio.get(
        '/account/status',
      ).timeout(
        apiTimeout,
        onTimeout: () => throw TimeoutException('Account status check timeout'),
      );

      final isBlocked = response.data['is_blocked'] == true;

      if (isBlocked) {
        AppLogger.e('🚫 Account is blocked', 'AuthCheckHelper');
        return {
          'isBlocked': true,
          'reason': response.data['block_reason'] ?? 'Account blocked',
          'blockedUntil': response.data['blocked_until'] != null
              ? DateTime.parse(response.data['blocked_until'] as String)
              : null,
        };
      }

      AppLogger.i('✅ Account status is OK', 'AuthCheckHelper');
      return {'isBlocked': false};
    } catch (e) {
      // Не блокируем вход при ошибке проверки статуса
      AppLogger.w('⚠️ Failed to check account status (non-blocking): $e', 'AuthCheckHelper');
      return {'isBlocked': false};
    }
  }

  /// ✅ ПРОВЕРКА ВЕРСИИ ПРИЛОЖЕНИЯ
  Future<Map<String, dynamic>> _checkAppVersion() async {
    try {
      AppLogger.d('📦 Checking app version requirements...', 'AuthCheckHelper');

      final response = await _apiService.dio.get(
        '/app/version-check',
      ).timeout(
        apiTimeout,
        onTimeout: () => throw TimeoutException('App version check timeout'),
      );

      final requiresUpdate = response.data['requires_update'] == true;
      final requiredVersion = response.data['min_required_version'] as String?;

      if (requiresUpdate) {
        AppLogger.w('⚠️ App update required: minimum version $requiredVersion', 'AuthCheckHelper');
        return {
          'requiresUpdate': true,
          'requiredVersion': requiredVersion,
        };
      }

      AppLogger.i('✅ App version is compatible', 'AuthCheckHelper');
      return {'requiresUpdate': false};
    } catch (e) {
      // Не блокируем вход при ошибке проверки версии
      AppLogger.w('⚠️ Failed to check app version (non-blocking): $e', 'AuthCheckHelper');
      return {'requiresUpdate': false};
    }
  }

  /// ✅ ВЫЧИСЛЕНИЕ DELAY ДЛЯ RETRY (экспоненциальный бэкоф)
  Duration _getRetryDelay(int attemptNumber) {
    return Duration(milliseconds: 500 * (1 << attemptNumber)); // 500ms, 1s, 2s
  }

  /// ✅ ПРОВЕРКА ОЧЕРЕДНЫХ ЗАПРОСОВ В ОЧЕРЕДИ
  /// Если запросы не отправляются - возвращает ошибку
  Future<bool> checkPendingRequests() async {
    try {
      AppLogger.d('🔍 [QUEUE] Checking for pending requests...', 'AuthCheckHelper');

      final prefs = await SharedPreferences.getInstance();
      final queuedRequests = prefs.getStringList('api_request_queue') ?? [];

      if (queuedRequests.isNotEmpty) {
        AppLogger.w('⚠️ [QUEUE] Found ${queuedRequests.length} pending requests', 'AuthCheckHelper');

        // Проверяем что первый запрос может быть отправлен
        // (если он уже в очереди долго - может быть проблема)
        final firstRequestTime = prefs.getInt('first_request_timestamp');
        if (firstRequestTime != null) {
          final age = DateTime.now().millisecondsSinceEpoch - firstRequestTime;
          if (age > 30000) { // 30 секунд
            AppLogger.e('🚨 [QUEUE] Request stuck in queue for ${age}ms!', 'AuthCheckHelper');
            // Очищаем очередь если запрос застрял
            await prefs.remove('api_request_queue');
            await prefs.remove('first_request_timestamp');
            return false;
          }
        }
      }

      return true;
    } catch (e) {
      AppLogger.w('Failed to check pending requests: $e', 'AuthCheckHelper');
      return true; // Не блокируем
    }
  }

  /// ✅ ПОЛНАЯ ДИАГНОСТИКА АВТОРИЗАЦИИ (для отладки)
  Future<Map<String, dynamic>> getDiagnostics() async {
    try {
      final token = await _storage.getAuthToken();
      final userId = await _storage.getUserId();
      final sessionId = await _storage.getSessionId();
      final prefs = await SharedPreferences.getInstance();
      final queuedRequests = prefs.getStringList('api_request_queue')?.length ?? 0;

      return {
        'hasToken': token != null && token.isNotEmpty,
        'tokenLength': token?.length ?? 0,
        'userId': userId,
        'hasSessionId': sessionId != null,
        'queuedRequests': queuedRequests,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      AppLogger.e('Failed to get diagnostics', 'AuthCheckHelper', e);
      return {'error': e.toString()};
    }
  }
}

/// ✅ ПРОВАЙДЕР ДЛЯ ВСПОМОГАТЕЛЬНОГО КЛАССА
final authCheckHelperProvider = Provider<AuthCheckHelper>((ref) {
  // Получаем сервисы из контекста
  final storage = StorageServiceExtended();

  // ApiService уже инициализирован в main.dart и переопределён
  // Создаём отдельный экземпляр для проверки, используя те же параметры
  final dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 15),
  ));

  final apiService = ApiService(dio);
  return AuthCheckHelper(apiService, storage);
});
