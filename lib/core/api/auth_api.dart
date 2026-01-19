import '../utils/logger.dart';
import 'api_core.dart';
import 'api_config.dart';
import 'models/auth_request.dart';
import 'models/auth_response.dart';
import 'models/api_error.dart';

/// API для аутентификации
class AuthApi {
  static const String _logTag = 'AuthApi';
  
  final ApiCore _apiCore;

  AuthApi(this._apiCore);

  /// Регистрирует нового пользователя
  /// Возвращает AuthResponse с токеном и данными пользователя
  Future<AuthResponse> register({
    required RegisterRequest request,
    Function(String message)? onStatusChanged,
  }) async {
    try {
      onStatusChanged?.call('Registering user...');
      AppLogger.i('📝 Registering user: ${request.phone}', _logTag);

      final response = await _apiCore.post<Map<String, dynamic>>(
        path: ApiConfig.registerEndpoint,
        data: request.toJson(),
        removeAuth: true,
        maxRetries: 2,
      );

      final authResponse = AuthResponse.fromJson(response);
      AppLogger.i('✅ Registration successful for user ${authResponse.userId}', _logTag);
      onStatusChanged?.call('Registration successful');

      return authResponse;
    } on ApiError catch (e) {
      AppLogger.e('❌ Registration failed: ${e.message}', _logTag);
      onStatusChanged?.call('Registration failed: ${e.message}');
      rethrow;
    } catch (e) {
      AppLogger.e('❌ Unexpected error during registration', _logTag, e);
      onStatusChanged?.call('Unexpected error during registration');
      rethrow;
    }
  }

  /// Логинит пользователя
  /// Возвращает AuthResponse с токеном и данными пользователя
  Future<AuthResponse> login({
    required LoginRequest request,
    Function(String message)? onStatusChanged,
  }) async {
    try {
      onStatusChanged?.call('Logging in...');

      final response = await _apiCore.post<Map<String, dynamic>>(
        path: ApiConfig.loginEndpoint,
        data: request.toJson(),
        removeAuth: true,
        maxRetries: 2,
      );

      final authResponse = AuthResponse.fromJson(response);
      AppLogger.i('✅ Login successful for user ${authResponse.userId}', _logTag);
      onStatusChanged?.call('Login successful');

      return authResponse;
    } on ApiError catch (e) {
      AppLogger.e('❌ Login failed: ${e.message}', _logTag);
      onStatusChanged?.call('Login failed: ${e.message}');
      rethrow;
    } catch (e) {
      AppLogger.e('❌ Unexpected error during login', _logTag, e);
      onStatusChanged?.call('Unexpected error during login');
      rethrow;
    }
  }

  /// Обновляет JWT токен при истечении
  /// Используется в фоне для восстановления сессии
  Future<RefreshTokenResponse> refreshToken({
    required String identifier,
    required String deviceId,
    required String deviceToken,
    Function(String message)? onStatusChanged,
  }) async {
    try {
      onStatusChanged?.call('Refreshing token...');
      AppLogger.i('🔄 Refreshing token for user: $identifier', _logTag);

      final request = RefreshTokenRequest(
        identifier: identifier,
        deviceId: deviceId,
        deviceToken: deviceToken,
      );

      final response = await _apiCore.post<Map<String, dynamic>>(
        path: ApiConfig.refreshTokenEndpoint,
        data: request.toJson(),
        removeAuth: true,
        maxRetries: ApiConfig.maxTokenRefreshRetries,
      );

      final refreshResponse = RefreshTokenResponse.fromJson(response);
      AppLogger.i('✅ Token refreshed successfully', _logTag);
      onStatusChanged?.call('Token refreshed');

      return refreshResponse;
    } on ApiError catch (e) {
      AppLogger.e('❌ Token refresh failed: ${e.message}', _logTag);
      onStatusChanged?.call('Token refresh failed: ${e.message}');
      rethrow;
    } catch (e) {
      AppLogger.e('❌ Unexpected error during token refresh', _logTag, e);
      onStatusChanged?.call('Unexpected error during token refresh');
      rethrow;
    }
  }

  /// Валидирует текущую сессию
  /// Возвращает информацию о сессии если она валидна
  Future<SessionValidationResponse> validateSession({
    Function(String message)? onStatusChanged,
  }) async {
    try {
      onStatusChanged?.call('Validating session...');
      AppLogger.i('🔍 Validating session', _logTag);

      final response = await _apiCore.get<Map<String, dynamic>>(
        path: ApiConfig.validateSessionEndpoint,
        maxRetries: ApiConfig.maxSessionValidationRetries,
      );

      final validationResponse = SessionValidationResponse.fromJson(response);
      
      if (validationResponse.isValid) {
        AppLogger.i('✅ Session is valid for user ${validationResponse.userId}', _logTag);
        onStatusChanged?.call('Session is valid');
      } else {
        AppLogger.w('⚠️ Session is invalid', _logTag);
        onStatusChanged?.call('Session is invalid');
      }

      return validationResponse;
    } on ApiError catch (e) {
      if (e.isUnauthorized) {
        AppLogger.w('⚠️ Session validation failed: Unauthorized', _logTag);
        onStatusChanged?.call('Session expired');
      } else {
        AppLogger.e('❌ Session validation failed: ${e.message}', _logTag);
        onStatusChanged?.call('Session validation failed: ${e.message}');
      }
      rethrow;
    } catch (e) {
      AppLogger.e('❌ Unexpected error during session validation', _logTag, e);
      onStatusChanged?.call('Unexpected error during session validation');
      rethrow;
    }
  }
}
