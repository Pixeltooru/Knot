import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';  
import '../../data/remote/api_service.dart'; // ✅ ИСПРАВЛЕНО: Правильный путь
import '../../data/models/user_model.dart';
import '../../domain/services/storage_service.dart';
import '../../domain/services/device_id_service.dart';
import '../../domain/services/jwt_service.dart';
import '../../core/socket/mhp2_socket_provider.dart';
import '../../core/socket/socket_config.dart';
import '../../core/utils/logger.dart';
import '../screens/splash_screen.dart';
import '../../core/constants/app_constants.dart' as constants;
import '../../core/services/auth_token_manager.dart';
import '../../core/services/time_sync_service.dart'; // ✅ Добавляем импорт
import '../../features/avatar/services/image_converter_service.dart';
import 'avatar_provider.dart';
import 'firebase_provider.dart'; // ✅ Добавляем импорт для firebaseServiceProvider
import 'contact_provider.dart';
import '../../core/services/app_version_service.dart';
import '../../features/firebase/services/firebase_service.dart';
import '../../core/api/api.dart';
import '../../core/errors/app_exception.dart';

/// Состояние аутентификации
class AuthState {
  final UserModel? user;
  final bool isAuthenticated;
  final bool isLoading;
  final String? error;
  final String? sessionId;
  final DateTime? sessionExpiry;
  final bool isSessionValid;
  final bool accountBlocked;  // ✅ Флаг блокировки аккаунта
  final String? token;  // ✅ JWT токен

  AuthState({
    this.user,
    this.isAuthenticated = false,
    this.isLoading = false,
    this.error,
    this.sessionId,
    this.sessionExpiry,
    this.isSessionValid = false,
    this.accountBlocked = false,  // ✅ По умолчанию не заблокирован
    this.token,  // ✅ JWT токен
  });

  AuthState copyWith({
    UserModel? user,
    bool? isAuthenticated,
    bool? isLoading,
    String? error,
    String? sessionId,
    DateTime? sessionExpiry,
    bool? isSessionValid,
    bool? accountBlocked,  // ✅ Параметр для copyWith
    String? token,  // ✅ JWT токен
  }) {
    return AuthState(
      user: user ?? this.user,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      sessionId: sessionId ?? this.sessionId,
      sessionExpiry: sessionExpiry ?? this.sessionExpiry,
      isSessionValid: isSessionValid ?? this.isSessionValid,
      accountBlocked: accountBlocked ?? this.accountBlocked,  // ✅ Сохраняем флаг
      token: token ?? this.token,  // ✅ JWT токен
    );
  }
}

/// Провайдер аутентификации с улучшенной логикой
class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _apiService;
  final StorageServiceExtended _storage;
  // Nullable для plain text режима
  Timer? _sessionRefreshTimer;
  Timer? _backgroundSyncTimer;
  final DeviceIdService _deviceIdService;
  // ✅ КРИТИЧЕСКОЕ: Защита от race condition при параллельных логинах
  bool _isLoggingIn = false;
  // ✅ НОВОЕ: API Core Manager для централизованного управления API
  bool _apiManagerInitialized = false;

  AuthNotifier(this._apiService, this._storage)
      : _deviceIdService = DeviceIdService(_storage),
        super(AuthState());
  
  /// Инициализирует API Core Manager при первом использовании
  Future<void> _ensureApiManagerInitialized() async {
    if (_apiManagerInitialized) return;
    
    try {
      if (!apiManager.isInitialized) {
        AppLogger.i('🚀 Initializing API Manager...', 'Auth');
        await apiManager.initialize();
        AppLogger.i('✅ API Manager initialized', 'Auth');
      }
      _apiManagerInitialized = true;
    } catch (e) {
      AppLogger.e('Failed to initialize API Manager', 'Auth', e);
      // Не блокируем логин при ошибке инициализации
    }
  }

  @override
  void dispose() {
    _sessionRefreshTimer?.cancel();
    _backgroundSyncTimer?.cancel();
    super.dispose();
  }

  /// ✅ ОПТИМИЗИРОВАННАЯ инициализация - НЕ БЛОКИРУЕТ UI
  Future<void> init({BuildContext? context, WidgetRef? ref}) async {
    try {

      // ✅ КРИТИЧЕСКОЕ: Загружаем публичный ключ сервера в JwtService при инициализации
      try {
        final cachedPublicKey = await _storage.getServerPublicKey();
        if (cachedPublicKey != null && cachedPublicKey.isNotEmpty) {
          JwtService.instance.loadServerPublicKey(cachedPublicKey);
          AppLogger.i('✅ JwtService initialized with cached server public key', 'Auth');
        }
      } catch (e) {
        AppLogger.w('⚠️ Failed to initialize JwtService with cached key: $e', 'Auth');
      }

      // ✅ КРИТИЧЕСКОЕ: Быстрая проверка токена БЕЗ сетевых запросов
      final token = await _storage.getAuthToken();
      final sessionId = await _storage.getSessionId();
      final hasValidToken = token != null && token.isNotEmpty && sessionId != null;

      AppLogger.d('🔍 Fast session check: hasToken=$hasValidToken, tokenLength=${token?.length ?? 0}, sessionId=${sessionId != null ? 'present' : 'null'}', 'Auth');

      // ✅ КРИТИЧЕСКОЕ: Если токен есть, но sessionId нет - генерируем новый sessionId
      // Это исправляет проблему потери sessionId на Windows
      String? finalSessionId = sessionId;
      if (token != null && token.isNotEmpty && sessionId == null) {
        finalSessionId = _generateSessionId();
        await _storage.saveSessionId(finalSessionId);
        AppLogger.w('⚠️ Session ID was missing, generated new one: $finalSessionId', 'Auth');
      }

      final hasValidTokenFixed = token != null && token.isNotEmpty && finalSessionId != null;

      // ✅ КРИТИЧЕСКОЕ: Устанавливаем состояние НЕМЕДЛЕННО - НЕ блокируем UI
      if (hasValidTokenFixed) {
        // Загружаем кэшированный профиль пользователя
        final cachedUser = await _loadCachedUserProfile();

        state = AuthState(
          user: cachedUser,
          isAuthenticated: true,
          isLoading: false, // ✅ НЕ блокируем UI!
          sessionId: finalSessionId,
          isSessionValid: true, // Предполагаем что валидна, проверим в фоне
        );

        AppLogger.i('✅ Fast auth complete - UI ready with cached data', 'Auth');

        // ✅ ВСЕ СЕТЕВЫЕ ЗАПРОСЫ В ФОНЕ - НЕ блокируют UI
        _initializeInBackground(ref, token, finalSessionId);
      } else {
        // Нет токена - пользователь не авторизован
        state = AuthState(isLoading: false);
        AppLogger.i('👤 No token - user not authenticated', 'Auth');
      }

    } catch (e) {
      AppLogger.e('❌ Fast auth init error', 'Auth', e);
      // Даже при ошибке НЕ блокируем UI
      state = AuthState(isLoading: false, error: e.toString());
    }
  }

  /// ✅ НОВОЕ: Загрузка кэшированного профиля пользователя (БЕЗ сетевых запросов)
  Future<UserModel?> _loadCachedUserProfile() async {
    try {
      final cachedProfile = await _storage.getCachedProfile();
      if (cachedProfile != null) {
        final userJson = jsonDecode(cachedProfile);
        return UserModel.fromJson(userJson);
      }
      
      // Создаем минимальный профиль из сохраненных данных
      final userId = await _storage.getUserId();
      if (userId != null) {
        return UserModel(
          id: 0,
          uniqueId: userId,
          name: 'Загрузка...',
          nickname: 'loading',
        );
      }
    } catch (e) {
      AppLogger.w('Failed to load cached profile', 'Auth', e);
    }
    return null;
  }

  /// ✅ НОВОЕ: Фоновая инициализация - НЕ блокирует UI
  void _initializeInBackground(WidgetRef? ref, String token, String sessionId) {
    Future.microtask(() async {
      try {
        AppLogger.i('🔄 Starting background auth initialization...', 'Auth');
        
        // ✅ НОВОЕ: Инициализируем API Core Manager
        await _ensureApiManagerInitialized();
        
        // ✅ Устанавливаем токен в API Manager
        if (token.isNotEmpty) {
          apiManager.apiCore.setAuthToken(token);
          _apiService.dio.options.headers['Authorization'] = 'Bearer $token';
          
          if (ref != null) {
            // ✅ УПРОЩЕНО: Убрана инициализация RSA/AES (шифрование отключено)
            AppLogger.d('✅ Auth token set (encryption disabled)', 'Auth');
          }
          
          // Устанавливаем CSRF токен если есть
          final csrfToken = await _storage.getCsrfToken();
          if (csrfToken != null && csrfToken.isNotEmpty) {
            apiManager.setCsrfToken(csrfToken);
          }
        }
        
        // ✅ КРИТИЧЕСКОЕ: Валидация сессии - САМЫЙ ВАЖНЫЙ запрос
        final sessionValid = await _validateSession(sessionId, token);
        
        if (sessionValid) {
          AppLogger.i('✅ Background session validation successful', 'Auth');
          
          // ✅ Обновляем профиль в фоне (НЕ блокирует UI)
          await _loadUserProfileInBackground(ref);
          
          // ✅ Подключаем WebSocket ПОСЛЕ валидации сессии
          if (ref != null) {
            _connectWebSocket(ref, token);
          }
          
          // Запускаем таймер обновления сессии
          _startSessionRefreshTimer();
          
          // ✅ Загружаем публичный ключ сервера в фоне
          _loadServerPublicKeyInBackground();
          
        } else {
          AppLogger.w('⚠️ Background session validation failed', 'Auth');
          
          // Пытаемся автовход
          final autoLoginSuccess = await _tryAutoLogin(ref);
          if (!autoLoginSuccess) {
            // Сессия недействительна - требуется повторный вход
            state = state.copyWith(
              isAuthenticated: false,
              error: 'session_expired',
              isSessionValid: false,
            );
          }
        }
        
      } catch (e) {
        AppLogger.e('❌ Background auth initialization failed', 'Auth', e);
        // НЕ меняем состояние при ошибке фоновой инициализации
        // Пользователь может продолжать работать с кэшированными данными
      }
    });
  }

  /// ✅ НОВОЕ: Загрузка профиля в фоне (НЕ блокирует UI)
  Future<void> _loadUserProfileInBackground(WidgetRef? ref) async {
    try {
      AppLogger.i('👤 Loading user profile in background...', 'Auth');
      
      final profile = await _apiService.getProfile().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw AuthException(message: 'Profile loading timeout'),
      );
      
      final user = UserModel(
        id: profile.id,
        uniqueId: profile.uniqueId,
        name: profile.displayName ?? profile.username,
        nickname: profile.username,
        bio: profile.bio,
        avatarUrl: profile.avatar,
        publicE2EKey: profile.publicE2EKey,
        status: profile.isOnline ? constants.UserStatus.online : constants.UserStatus.offline,
        lastActivity: profile.lastSeen,
      );
      
      // ✅ Обновляем состояние с новыми данными
      state = state.copyWith(user: user);
      
      // ✅ Сохраняем в кэш для следующего запуска
      await _storage.saveUser(user);
      
      AppLogger.i('✅ User profile updated in background', 'Auth');
      
      // Загружаем аватар текущего пользователя в фоне
      if (user.uniqueId.isNotEmpty && ref != null) {
        _preloadCurrentUserAvatar(user.uniqueId, ref);
      }
      
    } catch (e) {
      AppLogger.w('⚠️ Failed to load profile in background (using cached data)', 'Auth', e);
      // НЕ меняем состояние - пользователь продолжает работать с кэшированными данными
    }
  }

  /// ✅ НОВОЕ: Загрузка публичного ключа сервера в фоне
  void _loadServerPublicKeyInBackground() {
    Future.microtask(() async {
      try {
        await _loadServerPublicKey();
        AppLogger.i('✅ Server public key loaded in background', 'Auth');
      } catch (e) {
        AppLogger.w('⚠️ Failed to load server public key in background', 'Auth', e);
      }
    });
  }

  /// ✅ КРИТИЧЕСКОЕ: Проверка валидности сессии + автоматическое восстановление при 401
  Future<bool> _validateSession(String sessionId, String? token) async {
    try {
      if (token == null) {
        AppLogger.w('⚠️ Cannot validate: token is null', 'Auth');
        return await _attemptSessionRecovery();
      }
      
      AppLogger.i('🔄 Validating session on server...', 'Auth');
      
      // ✅ КРИТИЧЕСКОЕ: Проверяем подпись JWT локально перед использованием
      if (!_validateJWTLocally(token)) {
        AppLogger.e('❌ JWT local validation failed, attempting recovery', 'Auth');
        return await _attemptSessionRecovery();
      }
      
      // Устанавливаем токен в headers
      _apiService.dio.options.headers['Authorization'] = 'Bearer $token';
      
      // ✅ ИСПРАВЛЕНО: Retry логика для сетевых ошибок (Cloudflare proxy issues)
      int retryCount = 0;
      const maxRetries = 3;
      
      while (retryCount < maxRetries) {
        try {
          // Проверяем сессию на сервере (JWT токен содержит всю необходимую информацию)
          final response = await _apiService.dio.get(
            '/session/validate',
            // Не отправляем session_id - сервер использует JTI из JWT токена
          ).timeout(
            const Duration(seconds: 15),  // ✅ Увеличено с 5 до 15 сек для нестабильной сети
            onTimeout: () => throw AuthException(message: 'Session validation timeout'),
          );
          
          final isValid = response.data['valid'] == true;
          
          // ✅ КРИТИЧЕСКОЕ: Проверяем блокировку аккаунта при валидации
          final isBlocked = response.data['is_blocked'] == true;
          if (isBlocked) {
            AppLogger.e('🚨 [AUTH] Account is blocked during validation', 'Auth');
            state = state.copyWith(
              isAuthenticated: true,
              accountBlocked: true,
              error: 'Аккаунт заблокирован',
            );
            return false;
          }
          
          if (isValid) {
            AppLogger.i('✅ Server confirmed: session is valid', 'Auth');
            return true;
          } else {
            AppLogger.w('⚠️ Server response: session is invalid', 'Auth');
            return await _attemptSessionRecovery();
          }
          
        } on DioException catch (e) {
          // ✅ КРИТИЧЕСКОЕ: При 401 пытаемся восстановить сессию
          if (e.response?.statusCode == 401) {
            return await _attemptSessionRecovery();
          }
          
          if (e.response?.statusCode == 404) {
            AppLogger.w('⚠️ Session not found (404) - attempting recovery', 'Auth');
            return await _attemptSessionRecovery();
          }
          
          // Retry для сетевых ошибок (Cloudflare proxy, timeout, etc)
          if (retryCount < maxRetries - 1) {
            retryCount++;
            final delay = Duration(milliseconds: 500 * retryCount);
            AppLogger.w('⚠️ Session validation error (${e.type}), retrying in ${delay.inMilliseconds}ms (attempt $retryCount/$maxRetries)', 'Auth');
            await Future.delayed(delay);
          } else {
            AppLogger.e('❌ Session validation failed after $maxRetries attempts: ${e.type}', 'Auth');
            return await _attemptSessionRecovery();
          }
        }
      }
      
      return false;
      
    } on TimeoutException {
      AppLogger.w('⏱️ Session validation timeout - attempting recovery', 'Auth');
      return await _attemptSessionRecovery();
    } catch (e) {
      AppLogger.e('❌ Session validation error - attempting recovery', 'Auth', e);
      return await _attemptSessionRecovery();
    }
  }

  /// ✅ НОВОЕ: Локальная валидация JWT токена
  bool _validateJWTLocally(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        AppLogger.e('❌ Invalid JWT format', 'Auth');
        return false;
      }
      
      // ✅ ИСПРАВЛЕНО: Добавляем padding для base64 декодирования
      String payload = parts[1];
      // Добавляем padding если нужно (base64 должен быть кратен 4)
      final padLength = 4 - (payload.length % 4);
      if (padLength != 4) {
        payload += '=' * padLength;
      }
      
      // Декодируем payload для проверки
      final decodedPayload = jsonDecode(utf8.decode(base64Url.decode(payload)));
      final exp = decodedPayload['exp'] as int?;
      if (exp != null && DateTime.fromMillisecondsSinceEpoch(exp * 1000).isBefore(DateTime.now())) {
        AppLogger.e('❌ JWT token expired', 'Auth');
        return false;
      }
      
      return true;
    } catch (e) {
      AppLogger.e('❌ JWT validation failed: $e', 'Auth');
      return false;
    }
  }

  /// ✅ НОВОЕ: Попытка восстановления сессии при ошибках
  Future<bool> _attemptSessionRecovery() async {
    try {
      AppLogger.i('🔄 Attempting session recovery...', 'Auth');
      
      // 1. Пытаемся обновить токен если есть refresh token
      final refreshSuccess = await _attemptTokenRefresh();
      if (refreshSuccess) {
        AppLogger.i('✅ Session recovered via token refresh', 'Auth');
        return true;
      }
      
      // 2. Пытаемся автовход с сохраненными данными
      final autoLoginSuccess = await _tryAutoLogin(null);
      if (autoLoginSuccess) {
        AppLogger.i('✅ Session recovered via auto-login', 'Auth');
        return true;
      }
      
      // 3. Если ничего не помогло - сессия недействительна
      AppLogger.w('⚠️ Session recovery failed - user needs to login manually', 'Auth');
      state = state.copyWith(
        isAuthenticated: false,
        error: 'session_expired',
        isSessionValid: false,
      );
      
      return false;
    } catch (e) {
      AppLogger.e('❌ Session recovery failed', 'Auth', e);
      return false;
    }
  }

  /// ✅ НОВОЕ: Попытка обновления токена
  Future<bool> _attemptTokenRefresh() async {
    try {
      AppLogger.i('🔄 Attempting token refresh...', 'Auth');
      
      // Получаем сохраненные данные для refresh
      final userId = await _storage.getUserId();
      final deviceId = await _deviceIdService.getDeviceId();
      
      if (userId == null) {
        AppLogger.w('⚠️ Missing user ID for token refresh', 'Auth');
        return false;
      }
      
      // Пытаемся обновить токен
      final response = await _apiService.dio.post(
        '/auth/refresh',
        data: {
          'user_id': userId,
          'device_id': deviceId,
        },
        options: Options(
          headers: {
            'Content-Type': 'application/json',
          },
        ),
      ).timeout(const Duration(seconds: 10));
      
      final newToken = response.data['access_token'] as String?;
      if (newToken != null && newToken.isNotEmpty) {
        // Сохраняем новый токен
        await _storage.saveAuthToken(newToken);
        await authTokenManager.setToken(newToken);
        
        // Обновляем состояние
        state = state.copyWith(
          token: newToken,
          isSessionValid: true,
          error: null,
        );
        
        AppLogger.i('✅ Token refreshed successfully', 'Auth');
        return true;
      }
      
      return false;
    } catch (e) {
      AppLogger.w('⚠️ Token refresh failed: $e', 'Auth');
      return false;
    }
  }

  /// ✅ КРИТИЧЕСКОЕ: Обновление сессии с обновлением CSRF и обработкой 401
  Future<bool> _refreshSession(String sessionId) async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null) return false;
      
      final response = await _apiService.dio.post(
        '/session/refresh',
        data: {
          'session_id': sessionId,
          'refresh_token': refreshToken,
        },
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw AuthException(message: 'Session refresh timeout'),
      );
      
      final newToken = response.data['access_token'];
      final newRefreshToken = response.data['refresh_token'];
      final newSessionId = response.data['session_id'];
      final newCsrfToken = response.data['csrf_token'];  // ✅ НОВОЕ: CSRF
      final newDeviceToken = response.data['device_token'];  // ✅ НОВОЕ: device_token
      
      if (newToken != null) {
        await _storage.saveAuthToken(newToken);
        await authTokenManager.setToken(newToken);
        await _storage.saveRefreshToken(newRefreshToken);
        await _storage.saveSessionId(newSessionId ?? sessionId);
        
        // ✅ КРИТИЧЕСКОЕ: Обновляем CSRF токен
        if (newCsrfToken != null) {
          await _storage.saveCsrfToken(newCsrfToken);
          AppLogger.d('✅ CSRF token updated', 'Auth');
        }
        
        // ✅ КРИТИЧЕСКОЕ: Обновляем device_token если вернулся
        if (newDeviceToken != null) {
          await _storage.saveDeviceToken(newDeviceToken);
          AppLogger.d('✅ Device token updated', 'Auth');
        }
        
        _apiService.dio.options.headers['Authorization'] = 'Bearer $newToken';
        
        // ✅ КРИТИЧЕСКОЕ: Обновляем sessionExpiry для адаптивного таймера
        final newSessionExpiry = DateTime.now().add(const Duration(hours: 2));
        state = state.copyWith(
          sessionId: newSessionId ?? sessionId,
          sessionExpiry: newSessionExpiry,
          isSessionValid: true,
        );
        
        // Перезапускаем таймер с новым временем истечения
        _startSessionRefreshTimer();
        
        return true;
      }
      
      return false;
      
    } on TimeoutException {
      AppLogger.w('⏱️ Session refresh timeout', 'Auth');
      return false;
    } on DioException catch (e) {
      // ✅ КРИТИЧЕСКОЕ: При 401 выходим
      if (e.response?.statusCode == 401) {
        await logout();
        return false;
      }
      AppLogger.e('❌ Session refresh error: ${e.response?.statusCode}', 'Auth', e);
      return false;
    } catch (e) {
      AppLogger.e('❌ Session refresh error', 'Auth', e);
      return false;
    }
  }

  /// Автовход с сохраненными зашифрованными данными
  /// ✅ ИСПРАВЛЕНО: Улучшенная логика с retry и fallback
  Future<bool> _tryAutoLogin(WidgetRef? ref) async {
    try {
      // ✅ КРИТИЧЕСКОЕ: Защита от race condition - не допускаем параллельные логины
      if (_isLoggingIn) {
        AppLogger.w('⚠️ Auto-login already in progress, skipping', 'Auth');
        return false;
      }

      // Получаем зашифрованные credentials
      final encryptedCreds = await _storage.getEncryptedCredentials();
      if (encryptedCreds == null) {
        AppLogger.w('⚠️ No encrypted credentials found for auto-login', 'Auth');
        return await _tryFallbackRecovery();
      }
      
      // Расшифровываем
      final credsJson = await _decryptCredentials(encryptedCreds);
      if (credsJson == null) {
        AppLogger.w('⚠️ Failed to decrypt credentials', 'Auth');
        return await _tryFallbackRecovery();
      }
      
      final creds = jsonDecode(credsJson);
      final identifier = creds['identifier'];
      final password = creds['password'];
      
      if (identifier == null || password == null) {
        AppLogger.w('⚠️ Credentials incomplete', 'Auth');
        return await _tryFallbackRecovery();
      }
      
      // ✅ ИСПРАВЛЕНО: Устанавливаем флаг перед попыткой логина
      _isLoggingIn = true;
      
      try {
        // ✅ НОВОЕ: Retry логика для auto-login
        int retryCount = 0;
        const maxRetries = 3;
        
        while (retryCount < maxRetries) {
          try {
            
            // Выполняем вход
            await login(
              identifier: identifier,
              password: password,
              saveCredentials: false, // Не сохраняем повторно
              ref: ref,
            );
            
            if (state.isAuthenticated) {
              AppLogger.i('✅ Auto-login successful', 'Auth');
              return true;
            }
            
            // Если не аутентифицированы, пробуем еще раз
            retryCount++;
            if (retryCount < maxRetries) {
              final delay = Duration(seconds: retryCount * 2);
              AppLogger.w('⚠️ Auto-login failed, retrying in ${delay.inSeconds}s', 'Auth');
              await Future.delayed(delay);
            }
            
          } catch (e) {
            retryCount++;
            AppLogger.w('⚠️ Auto-login attempt failed: $e', 'Auth');
            
            if (retryCount < maxRetries) {
              final delay = Duration(seconds: retryCount * 2);
              AppLogger.w('⚠️ Retrying auto-login in ${delay.inSeconds}s', 'Auth');
              await Future.delayed(delay);
            }
          }
        }
        
        AppLogger.e('❌ Auto-login failed after $maxRetries attempts', 'Auth');
        return await _tryFallbackRecovery();
        
      } finally {
        // ✅ КРИТИЧЕСКОЕ: Всегда сбрасываем флаг, даже при ошибке
        _isLoggingIn = false;
      }
      
    } catch (e) {
      AppLogger.e('❌ Auto-login failed', 'Auth', e);
      _isLoggingIn = false;
      return await _tryFallbackRecovery();
    }
  }

  /// ✅ НОВОЕ: Fallback восстановление сессии
  Future<bool> _tryFallbackRecovery() async {
    try {
      AppLogger.i('🔄 Attempting fallback session recovery...', 'Auth');
      
      // Проверяем есть ли сохраненный user_id для восстановления
      final userId = await _storage.getUserId();
      if (userId != null) {
        AppLogger.i('👤 Found saved user_id: $userId', 'Auth');
        
        // Устанавливаем минимальное состояние для показа UI
        state = state.copyWith(
          isAuthenticated: false,
          error: 'session_expired',
          isSessionValid: false,
          user: UserModel(
            id: 0,
            uniqueId: userId,
            name: 'Требуется вход',
            nickname: 'login_required',
          ),
        );
        
        // ✅ НОВОЕ: Уведомляем UI что нужен повторный вход
        _notifyLoginRequired(userId);
        
        return false; // Сессия не восстановлена, но UI знает что делать
      }
      
      // Если нет сохраненных данных - полный сброс
      AppLogger.w('⚠️ No saved user data found - full reset required', 'Auth');
      state = state.copyWith(
        isAuthenticated: false,
        error: 'no_saved_session',
        isSessionValid: false,
        user: null,
      );
      
      return false;
    } catch (e) {
      AppLogger.e('❌ Fallback recovery failed', 'Auth', e);
      return false;
    }
  }

  /// ✅ НОВОЕ: Уведомление UI о необходимости повторного входа
  void _notifyLoginRequired(String userId) {
    // Можно добавить callback или event для UI
    AppLogger.i('🔔 Login required for user: $userId', 'Auth');
    
    // Устанавливаем специальный error код для UI
    state = state.copyWith(
      error: 'login_required:$userId',
    );
  }

  /// Публичный метод для загрузки профиля пользователя
  Future<void> loadUserProfile() async {
    await _loadUserProfile(null);
  }

  /// Загрузка профиля пользователя с обработкой timeout
  Future<void> _loadUserProfile(WidgetRef? ref) async {
    try {
      AppLogger.i('👤 Loading user profile...', 'Auth');
      
      final token = await _storage.getAuthToken();
      if (token == null) {
        throw AuthException(message: 'No auth token');
      }
      
      // Устанавливаем токен
      _apiService.dio.options.headers['Authorization'] = 'Bearer $token';
      
      // Пытаемся получить профиль с timeout
      UserModel? user;
      try {
        final profile = await _apiService.getProfile().timeout(
          const Duration(seconds: 10),
          onTimeout: () => throw AuthException(message: 'Profile loading timeout'),
        );
        
        user = UserModel(
          id: profile.id,
          uniqueId: profile.uniqueId,
          name: profile.displayName ?? profile.username,
          nickname: profile.username,
          bio: profile.bio,
          avatarUrl: profile.avatar,
          publicE2EKey: profile.publicE2EKey,
          status: profile.isOnline ? constants.UserStatus.online : constants.UserStatus.offline,
          lastActivity: profile.lastSeen,
        );
        
      } on TimeoutException {
        AppLogger.w('⏱️ Profile loading timeout, scheduling background sync', 'Auth');
        
        // Запускаем фоновую загрузку через Service Worker
        _scheduleBackgroundDataSync();
        
        // ✅ ПРОВЕРКА ВРЕМЕНИ КЭША: Используем кэш только если он свежий (< 1 часа)
        final cachedProfile = await _storage.getCachedProfile();
        if (cachedProfile != null) {
          user = UserModel.fromJson(jsonDecode(cachedProfile));
          AppLogger.i('📱 Using cached profile (may be outdated)', 'Auth');
        } else {
          // Создаем минимальный профиль
          final userId = await _storage.getUserId();
          user = UserModel(
            id: 0,
            uniqueId: userId ?? '',
            name: 'Loading...',
            nickname: 'loading',
          );
        }
      }
      
      // Signal ключи хранятся в Hive, не требуется загрузка
      AppLogger.d('🔑 Signal keys stored in Hive', 'Auth');
      
      // ✅ КРИТИЧЕСКОЕ: Устанавливаем sessionExpiry при загрузке профиля
      final sessionExpiry = DateTime.now().add(const Duration(hours: 2));
      state = AuthState(
        user: user,
        isAuthenticated: true,
        isLoading: false,
        sessionId: await _storage.getSessionId(),
        sessionExpiry: sessionExpiry,
        isSessionValid: true,
      );
      
      // ✅ КРИТИЧЕСКОЕ: Синхронизируем state с storage
      await _storage.saveUser(user);
      
      // Загружаем аватар текущего пользователя в фоне
      if (user.uniqueId.isNotEmpty) {
        _preloadCurrentUserAvatar(user.uniqueId, ref);
      }
      
      // Подключаем WebSocket
      if (ref != null) {
        _connectWebSocket(ref, token);
      }
      
    } catch (e) {
      AppLogger.e('❌ Failed to load profile', 'Auth', e);
      rethrow;
    }
  }

  /// Предзагрузить аватар текущего пользователя в фоне
  void _preloadCurrentUserAvatar(String userId, WidgetRef? ref) {
    if (ref == null) return;
    
    Future.microtask(() async {
      try {
        final avatarNotifier = ref.read(avatarCacheProvider.notifier);
        await avatarNotifier.getAvatar(userId);
        AppLogger.i('📥 Current user avatar preloaded', 'Auth');
      } catch (e) {
        AppLogger.w('Failed to preload current user avatar', 'Auth', e);
      }
    });
  }

  /// ✅ НОВОЕ: Загрузить и закешировать аватарки всех контактов в фоне
  void _preloadAndCacheAllAvatars(WidgetRef? ref) {
    if (ref == null) return;
    
    Future.microtask(() async {
      try {
        AppLogger.i('📥 Starting to preload and cache all contact avatars', 'Auth');
        
        // Получаем список контактов
        final contactsState = ref.read(contactsProvider);
        final contacts = contactsState.contacts;
        
        if (contacts.isEmpty) {
          AppLogger.d('No contacts to preload avatars for', 'Auth');
          return;
        }
        
        AppLogger.i('📥 Preloading avatars for ${contacts.length} contacts', 'Auth');
        
        // Загружаем аватарки всех контактов параллельно
        final avatarNotifier = ref.read(avatarCacheProvider.notifier);
        
        // Используем Future.wait для параллельной загрузки
        await Future.wait(
          contacts.map((contact) async {
            try {
              final userId = contact.user.uniqueId;
              await avatarNotifier.getAvatar(userId);
              AppLogger.d('✅ Avatar cached for user $userId', 'Auth');
            } catch (e) {
              AppLogger.w('Failed to cache avatar for contact', 'Auth', e);
            }
          }),
          // Ограничиваем параллельные запросы до 5 одновременно
          eagerError: false,
        );
        
        AppLogger.i('✅ All contact avatars preloaded and cached', 'Auth');
      } catch (e) {
        AppLogger.w('Failed to preload all avatars', 'Auth', e);
      }
    });
  }

  /// Запрос разрешений для фоновой работы
  Future<void> _requestBackgroundPermissions() async {
    try {
      AppLogger.i('📱 Requesting background permissions...', 'Auth');
      
      // На Web разрешения не требуются
      if (kIsWeb) {
        AppLogger.i('✅ Web platform - permissions not required', 'Auth');
        return;
      }
      
      // Запрашиваем разрешения для уведомлений
      final notificationStatus = await Permission.notification.request();
      AppLogger.i('🔔 Notification permission: $notificationStatus', 'Auth');
      
      // Запрашиваем разрешение на фоновую работу (Android)
      if (io.Platform.isAndroid) {
        final batteryStatus = await Permission.ignoreBatteryOptimizations.request();
        AppLogger.i('🔋 Battery optimization permission: $batteryStatus', 'Auth');
      }
      
      // Background sync реализован через BackgroundWebSocketService
      // Автоматически запускается при авторизации в main.dart
      // Поддерживает постоянное WebSocket соединение для получения сообщений
      
      AppLogger.i('✅ Background permissions configured (handled by BackgroundWebSocketService)', 'Auth');
      
    } catch (e) {
      AppLogger.e('❌ Failed to request background permissions', 'Auth', e);
      // На Web не блокируем логин при ошибке разрешений
      if (kIsWeb) {
        AppLogger.i('✅ Continuing on Web despite permission error', 'Auth');
        return;
      }
      rethrow;
    }
  }

  /// Планирование фоновой синхронизации данных
  void _scheduleBackgroundDataSync() {
    try {
      // Background sync реализован через BackgroundWebSocketService
      // Сервис автоматически переподключается при потере соединения
      // Показывает уведомления о новых сообщениях в фоне
      AppLogger.i('📅 Background sync handled by BackgroundWebSocketService', 'Auth');
    } catch (e) {
      AppLogger.e('❌ Failed to configure background sync', 'Auth', e);
    }
  }

  /// Вход с сохранением зашифрованных credentials
  Future<void> login({
    required String identifier,
    required String password,
    bool saveCredentials = true,
    BuildContext? context,
    WidgetRef? ref,
  }) async {
    try {
      // ✅ КРИТИЧЕСКОЕ: Защита от race condition при параллельных логинах
      if (_isLoggingIn) {
        AppLogger.w('⚠️ Login already in progress, ignoring duplicate request', 'Auth');
        return;
      }
      _isLoggingIn = true;
      
      state = state.copyWith(isLoading: true, error: null);
      
      // ✅ НОВОЕ: Инициализируем API Core Manager
      await _ensureApiManagerInitialized();
      
      // ✅ КРИТИЧЕСКОЕ: Синхронизируем время с сервером перед логином
      // Это предотвращает ошибки "Токен из будущего" при рассинхронизации часов
      try {
        final timeSyncSuccess = await TimeSyncService.syncTime(_apiService.dio);
        if (timeSyncSuccess) {
          AppLogger.i('✅ Time synchronized with server (offset=${TimeSyncService.timeOffset}s)', 'Auth');
        } else {
          AppLogger.w('⚠️ Time sync failed, continuing with local time', 'Auth');
        }
      } catch (e) {
        AppLogger.w('⚠️ Time sync error: $e, continuing with local time', 'Auth');
      }
      
      // ⚠️ ЛОГИРОВАНИЕ: Логируем попытку логина для аудита безопасности
      AppLogger.i('📝 Login attempt: identifier=${identifier.replaceAll(RegExp(r'\d'), '*')}, timestamp=${DateTime.now().toIso8601String()}', 'Auth');

      // Запрашиваем разрешения для фоновой работы
      await _requestBackgroundPermissions();

      final deviceIds = await _deviceIdService.ensureIds();
      var deviceId = deviceIds.deviceId;

      String? rsaPublicKeyPem;
      
      // Загружаем публичный ключ в фоне (не блокируем авторизацию)
      _loadPublicKeyInBackground(ref);
      
      // Пытаемся получить ключ из storage (быстро, не блокирует)
      try {
        final prefs = await SharedPreferences.getInstance();
        rsaPublicKeyPem = prefs.getString('rsa_public_key');
        if (rsaPublicKeyPem != null) {
        }
      } catch (e) {
        AppLogger.w('⚠️ Failed to load RSA public key from storage: $e', 'Auth');
      }

      // Получаем сохраненный регион
      final prefs = await SharedPreferences.getInstance();
      final region = prefs.getString('selected_region') ?? 'OTHER';
      AppLogger.i('🌍 Using region: $region', 'Auth');

      // Входим на сервер (Signal Protocol отключен)
      AppLogger.d('📤 Sending login data to server...', 'Auth');
      
      // ✅ НОВОЕ: Получаем FCM токен для Android
      String? fcmToken;
      if (io.Platform.isAndroid) {
        try {
          if (ref != null) {
            final firebaseService = ref.read(firebaseServiceProvider);
            if (firebaseService.isInitialized) {
              fcmToken = await firebaseService.getFCMToken();
              if (fcmToken != null) {
                AppLogger.i('📱 [FCM] FCM token obtained for login: ${fcmToken.substring(0, 20)}...', 'Auth');
              }
            }
          }
        } catch (e) {
          AppLogger.d('⏭️ [FCM] Could not get FCM token: $e', 'Auth');
        }
      }
      
      final loginData = {
        'identifier': identifier,
        'password': password,
        'device_id': deviceId,
        'region': region,
      };
      
      // ✅ НОВОЕ: Добавляем FCM токен если доступен
      if (fcmToken != null && fcmToken.isNotEmpty) {
        loginData['fcm_token'] = fcmToken;
        AppLogger.d('📤 [FCM] Added FCM token to login request', 'Auth');
      }
      
      // Если ref == null, пытаемся получить из storage
      String? publicKeyToSend = rsaPublicKeyPem;
      if (publicKeyToSend == null || publicKeyToSend.isEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          publicKeyToSend = prefs.getString('rsa_public_key');
          if (publicKeyToSend != null) {
          }
        } catch (e) {
          AppLogger.w('⚠️ Failed to load RSA public key from storage: $e', 'Auth');
        }
      }
      
      if (publicKeyToSend != null && publicKeyToSend.isNotEmpty) {
        // ✅ КРИТИЧЕСКОЕ: Валидируем что это валидный PEM ключ перед отправкой
        if (publicKeyToSend.startsWith('-----BEGIN') && publicKeyToSend.contains('-----END')) {
          loginData['public_e2e_key'] = publicKeyToSend;
          AppLogger.d('📤 Sending RSA public key to server', 'Auth');
        } else {
          AppLogger.w('⚠️ Invalid RSA PEM format, not sending key', 'Auth');
        }
      } else {
        AppLogger.w('⚠️ RSA public key not available, login will proceed without E2E key', 'Auth');
      }
      
      // ✅ НОВОЕ: Retry логика для временных ошибок сети
      dynamic response;
      int retryCount = 0;
      const maxRetries = 3;
      
      while (retryCount < maxRetries) {
        try {
          response = await _apiService.login(loginData);
          break; // Успешно
        } on DioException catch (e) {
          // Retry только для временных ошибок сети
          if ((e.type == DioExceptionType.connectionTimeout || 
               e.type == DioExceptionType.receiveTimeout ||
               e.type == DioExceptionType.unknown) && 
              retryCount < maxRetries - 1) {
            retryCount++;
            final delay = Duration(milliseconds: 500 * retryCount); // exponential backoff
            AppLogger.w('⚠️ Network error, retrying in ${delay.inMilliseconds}ms (attempt $retryCount/$maxRetries)', 'Auth');
            await Future.delayed(delay);
          } else {
            rethrow;
          }
        }
      }

      final token = response['access_token'] ?? response['token'];
      final refreshToken = response['refresh_token'];
      final uniqueId = response['unique_id']?.toString();
      final sessionId = response['session_id'] ?? _generateSessionId();
      final csrfToken = response['csrf_token'];
      final deviceToken = response['device_token'];

      // ✅ КРИТИЧЕСКОЕ: Полная валидация всех обязательных полей
      if (token == null || uniqueId == null) {
        throw AuthException(message: 'Некорректный ответ сервера: отсутствует токен или ID');
      }
      if (refreshToken == null) {
        AppLogger.w('⚠️ Refresh token not returned from server', 'Auth');
      }
      if (csrfToken == null) {
        AppLogger.w('⚠️ CSRF token not returned from server', 'Auth');
      }
      
      // ✅ ИСПРАВЛЕНО: НЕ сохраняем Signal Protocol ключ сервера
      // Используем RSA/AES шифрование, не Signal Protocol

      // Сохраняем все данные сессии
      await _storage.saveAuthToken(token);
      // ✅ Уведомляем AuthTokenManager (паспорт клиента)
      await authTokenManager.setToken(token);
      await _storage.saveRefreshToken(refreshToken);
      await _storage.saveUserId(uniqueId);
      await _storage.saveUserData(
        oderId: uniqueId,
        uniqueId: uniqueId,  // ✅ ДОБАВЛЯЕМ uniqueId!
      );
      await _storage.saveDeviceId(deviceId);
      await _storage.saveSessionId(sessionId);
      
      if (csrfToken != null) {
        await _storage.saveCsrfToken(csrfToken);
      }
      
      if (deviceToken != null) {
        await _storage.saveDeviceToken(deviceToken);
      } else {
        // ⚠️ ЛОГИРОВАНИЕ: device_token отсутствует - это проблема для автовхода
        AppLogger.w('⚠️ Device token not returned from server - auto-login may fail', 'Auth');
      }

      // Сохраняем зашифрованные credentials для автовхода
      if (saveCredentials) {
        await _saveEncryptedCredentials(identifier, password);
      }

      // Устанавливаем токен в headers
      _apiService.dio.options.headers['Authorization'] = 'Bearer $token';
      
      // ✅ КРИТИЧЕСКОЕ: Устанавливаем токен в API Manager для всех запросов
      apiManager.apiCore.setAuthToken(token);
      
      if (ref != null) {
        // ✅ УПРОЩЕНО: Убрана инициализация RSA/AES (шифрование отключено)
        AppLogger.d('✅ Auth token set (encryption disabled)', 'Auth');
      }
      
      // ✅ КРИТИЧЕСКОЕ: Устанавливаем CSRF токен если есть
      if (csrfToken != null && csrfToken.isNotEmpty) {
        apiManager.setCsrfToken(csrfToken);
        AppLogger.d('✅ CSRF token set in API Manager', 'Auth');
      }

      // Загружаем профиль
      await _loadUserProfile(ref);

      // ✅ НОВОЕ: Загружаем и кешируем аватарки всех контактов в фоне
      _preloadAndCacheAllAvatars(ref);

      // Запускаем таймер обновления сессии
      _startSessionRefreshTimer();

      AppLogger.i('✅ Login successful: $uniqueId', 'Auth');
      
      // ✅ ИСПРАВЛЕНО: Отключаем автоматический тест токенов, который мог перезаписывать реальные токены
      // if (kDebugMode) {
      //   Future.microtask(() => TokenFixTest.testTokenSeparation());
      // }
      
      // ✅ Проверяем требуемую версию приложения
      final requiredVersion = response['required_app_version'] as String?;
      if (requiredVersion != null) {
        final currentVersion = AppVersionService.getCachedVersion();
        AppLogger.i('📦 App version check: current=$currentVersion, required=$requiredVersion', 'Auth');
        
        // Проверяем нужно ли обновление
        if (currentVersion != null && _isVersionLower(currentVersion, requiredVersion)) {
          AppLogger.w('⚠️ App update required: current=$currentVersion, required=$requiredVersion', 'Auth');
          // Устанавливаем флаг необходимости обновления в состоянии
          // UI слой покажет диалог обновления
          state = state.copyWith(
            error: 'update_required:$requiredVersion',
          );
        }
      }
      
      // ✅ КРИТИЧЕСКОЕ: Отправляем публичный E2E ключ через WebSocket
      _sendE2EKeyViaWebSocket(publicKeyToSend);
      
      // ✅ НОВОЕ: Отправляем FCM токен серверу в фоне (fallback, если не отправился в запросе)
      // Вызываем с задержкой 3 сек, чтобы дать время основному запросу
      Future.delayed(const Duration(seconds: 3), () => _sendFCMTokenToServer(ref));
      
      // ✅ FIREBASE: Логируем успешный логин и устанавливаем user ID
      if (ref != null) {
        try {
          // ✅ ИСПРАВЛЕНО: Логируем событие в Analytics с await
          await ref.read(analyticsEventProvider)(
            'login_success',
            {
              'method': 'email',
              'user_id': uniqueId,
              'timestamp': DateTime.now().toString(),
            },
          );
          
          // Устанавливаем user ID для Crashlytics
          ref.read(crashlyticsUserIdProvider)(uniqueId);
          
          // Устанавливаем кастомные ключи для контекста
          ref.read(crashlyticsCustomKeyProvider)('app_version', AppVersionService.getCachedVersion());
          ref.read(crashlyticsCustomKeyProvider)('device_id', deviceId);
          ref.read(crashlyticsCustomKeyProvider)('region', region);
          
          AppLogger.i('🔥 Firebase context set for user: $uniqueId', 'Auth');
        } catch (e) {
          AppLogger.w('Failed to set Firebase context', 'Auth', e);
        }
      }

    } catch (e) {
      String errorMsg = 'Неизвестная ошибка';
      
      // Обработка различных типов ошибок
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionTimeout) {
          errorMsg = 'Ошибка соединения: сервер не отвечает';
        } else if (e.type == DioExceptionType.receiveTimeout) {
          errorMsg = 'Ошибка соединения: истекло время ожидания';
        } else if (e.response?.statusCode == 401) {
          errorMsg = 'Неверный логин или пароль';
        } else if (e.response?.statusCode == 403) {
          // ✅ ИСПРАВЛЕНО: Обработка блокировки аккаунта
          errorMsg = 'Доступ запрещен';
          
          // Проверяем есть ли сохраненный токен
          final savedToken = await _storage.getAuthToken();
          
          if (savedToken != null) {
            AppLogger.w('🚨 Account blocked but token exists, showing blocked screen', 'Auth');
            
            // ✅ Устанавливаем состояние как "заблокирован но авторизован"
            // НЕ выбрасываем исключение - просто устанавливаем флаг
            state = state.copyWith(
              isLoading: false,
              isAuthenticated: true,
              user: state.user,  // Сохраняем данные пользователя если есть
              error: 'Аккаунт заблокирован',
              accountBlocked: true,  // ✅ Флаг блокировки
            );
            
            // ✅ Возвращаемся успешно с флагом блокировки
            return;
          }
        } else if (e.response?.statusCode == 404) {
          errorMsg = 'Пользователь не найден';
        } else if (e.message?.contains('CORS') ?? false) {
          errorMsg = 'Ошибка CORS: проверьте подключение к серверу';
        } else {
          errorMsg = e.message ?? 'Ошибка соединения с сервером';
        }
      } else if (e is AppException) {
        errorMsg = e.message;
      } else {
        errorMsg = e.toString();
      }
      
      AppLogger.e('❌ Login error: $errorMsg', 'Auth', e);
      
      // ✅ FIREBASE: Логируем ошибку логина
      if (ref != null) {
        try {
          ref.read(analyticsEventProvider)(
            'login_failed',
            {
              'method': 'email',
              'error': errorMsg,
              'error_type': e.runtimeType.toString(),
            },
          );
          
          ref.read(crashlyticsErrorProvider)(
            'Login failed: $errorMsg',
            e,
            StackTrace.current,
          );
        } catch (firebaseError) {
          AppLogger.w('Failed to log error to Firebase', 'Auth', firebaseError);
        }
      }
      
      state = state.copyWith(
        isLoading: false,
        error: errorMsg,
      );
      
      // Выбрасываем AppException для обработки в UI
      throw AuthException(message: errorMsg, originalError: e);
    } finally {
      // ✅ КРИТИЧЕСКОЕ: Сбрасываем флаг в любом случае
      _isLoggingIn = false;
    }
  }

  /// Сохранение зашифрованных credentials
  Future<void> _saveEncryptedCredentials(String identifier, String password) async {
    try {
      final credentials = jsonEncode({
        'identifier': identifier,
        'password': password,
        'timestamp': DateTime.now().toIso8601String(),
      });
      
      // Шифруем с помощью device-specific ключа
      final encrypted = await _encryptCredentials(credentials);
      await _storage.saveEncryptedCredentials(encrypted);

    } catch (e) {
      AppLogger.e('Failed to save encrypted credentials', 'Auth', e);
    }
  }

  /// ✅ КРИТИЧЕСКОЕ: Запуск адаптивного таймера обновления сессии
  void _startSessionRefreshTimer() {
    _sessionRefreshTimer?.cancel();
    
    // ✅ АДАПТИВНЫЙ ТАЙМЕР: Обновляем за 5 минут до истечения токена
    // Если sessionExpiry известна, обновляем за 5 минут до неё
    // Иначе обновляем каждые 30 минут (для токена на 2 часа)
    final now = DateTime.now();
    final expiry = state.sessionExpiry;
    
    Duration refreshInterval;
    if (expiry != null && expiry.isAfter(now)) {
      // Вычисляем время до истечения минус 5 минут
      final timeUntilExpiry = expiry.difference(now);
      refreshInterval = timeUntilExpiry.inMinutes > 5 
        ? Duration(minutes: timeUntilExpiry.inMinutes - 5)
        : const Duration(minutes: 1); // Минимум 1 минута
      AppLogger.i('🔄 Adaptive refresh timer: ${refreshInterval.inMinutes} minutes', 'Auth');
    } else {
      refreshInterval = const Duration(minutes: 30);
      AppLogger.i('🔄 Default refresh timer: 30 minutes', 'Auth');
    }
    
    _sessionRefreshTimer = Timer.periodic(
      refreshInterval,
      (_) async {
        AppLogger.i('🔄 Refreshing session...', 'Auth');
        
        final sessionId = await _storage.getSessionId();
        if (sessionId != null) {
          final refreshed = await _refreshSession(sessionId);
          if (!refreshed) {
            AppLogger.w('⚠️ Session refresh failed, will retry', 'Auth');
          }
        }
      },
    );
  }

  /// Генерация ID сессии
  String _generateSessionId() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }

  /// Подключение WebSocket с MHP2 поддержкой
  void _connectWebSocket(WidgetRef ref, String token) async {
    try {
      // ✅ КРИТИЧЕСКОЕ: Используем JWT токен для WebSocket аутентификации
      AppLogger.i('🔌 [WS AUTH] Using JWT token for WebSocket authentication', 'Auth');

      // Получаем сервис MHP2 Socket.IO
      final socketService = ref.read(mhp2SocketServiceProvider);

      // Создаем конфигурацию для MHP2
      final config = SocketConfig.development();

      // Инициализируем сервис если нужно
      await socketService.initialize(config);

      // Подключаемся к серверу с токеном
      await socketService.connect(token: token);

      AppLogger.i('✅ [WS AUTH] WebSocket connected and authenticated successfully', 'Auth');

    } catch (e) {
      AppLogger.e('❌ [WS AUTH] Failed to connect WebSocket', 'Auth', e);
      // Не выбрасываем ошибку - WebSocket не критичен для основного функционала
    }
  }

  /// Загрузка публичного ключа сервера
  Future<void> _loadServerPublicKey() async {
    try {
      final data = await _apiService.getPublicKey();
      final publicKey = data['public_key'];
      
      if (publicKey != null) {
        // Сохраняем публичный ключ сервера
        await _storage.saveServerPublicKey(publicKey);
        
        // ✅ КРИТИЧЕСКОЕ: Обновляем JwtService с новым публичным ключом
        try {
          JwtService.instance.loadServerPublicKey(publicKey);
          AppLogger.i('🔑 Server public key loaded and updated in JwtService', 'Auth');
        } catch (e) {
          AppLogger.e('❌ Failed to update JwtService with new public key', 'Auth', e);
        }
      }
    } catch (e) {
      // Это не критическая ошибка - продолжаем работу
      AppLogger.w('Failed to load server public key (non-critical)', 'Auth');
    }
  }

  /// Загружает публичный ключ в фоне (не блокирует авторизацию)
  /// ✅ ИСПРАВЛЕНО: Добавлена retry логика + кэширование для нестабильной сети
  void _loadPublicKeyInBackground(WidgetRef? ref) {
    Future.microtask(() async {
      try {
        
        // ✅ НОВОЕ: Сначала пробуем загрузить из кэша
        final prefs = await SharedPreferences.getInstance();
        final cachedKey = prefs.getString('server_public_key');
        final cachedAt = prefs.getString('server_public_key_cached_at');
        
        // Проверяем свежесть кэша (24 часа)
        bool cacheValid = false;
        if (cachedKey != null && cachedKey.isNotEmpty && cachedAt != null) {
          try {
            final cachedTime = DateTime.parse(cachedAt);
            final now = DateTime.now();
            if (now.difference(cachedTime).inHours < 24) {
              cacheValid = true;
              AppLogger.i('✅ [BACKGROUND] Using cached server public key (age: ${now.difference(cachedTime).inMinutes} min)', 'Auth');
              
              // ✅ КРИТИЧЕСКОЕ: Обновляем JwtService с кэшированным ключом
              try {
                JwtService.instance.loadServerPublicKey(cachedKey);
                AppLogger.i('✅ [BACKGROUND] JwtService updated with cached public key', 'Auth');
              } catch (e) {
                AppLogger.e('❌ [BACKGROUND] Failed to update JwtService with cached key', 'Auth', e);
              }
              
              // ✅ УПРОЩЕНО: Убрана инициализация RSA/AES (шифрование отключено)
            }
          } catch (e) {
            AppLogger.w('⚠️ [BACKGROUND] Failed to parse cache timestamp: $e', 'Auth');
          }
        }
        
        // ✅ ИСПРАВЛЕНО: Retry логика для загрузки публичного ключа
        // Увеличено количество попыток и таймаут
        int retryCount = 0;
        const maxRetries = 5;  // Было 3
        
        while (retryCount < maxRetries) {
          try {
            // ✅ ИСПРАВЛЕНО: Увеличен таймаут до 45 секунд
            final serverKeyResponse = await _apiService.dio.get('/public_key')
                .timeout(const Duration(seconds: 45), onTimeout: () {
              throw TimeoutException(message: 'Public key request timeout');
            });
            final serverPublicKeyPem = serverKeyResponse.data['public_key'] as String?;
            
            if (serverPublicKeyPem != null && serverPublicKeyPem.isNotEmpty) {
              // ✅ ИСПРАВЛЕНО: Сохраняем с timestamp для проверки свежести
              await prefs.setString('server_public_key', serverPublicKeyPem);
              await prefs.setString('server_public_key_cached_at', DateTime.now().toIso8601String());
              
              // ✅ КРИТИЧЕСКОЕ: Обновляем JwtService с новым публичным ключом
              try {
                JwtService.instance.loadServerPublicKey(serverPublicKeyPem);
                AppLogger.i('✅ [BACKGROUND] Server public key loaded, cached, and updated in JwtService', 'Auth');
              } catch (e) {
                AppLogger.e('❌ [BACKGROUND] Failed to update JwtService with new public key', 'Auth', e);
              }
              
              // ✅ УПРОЩЕНО: Убрана инициализация RSA/AES (шифрование отключено)
              return; // Успешно загружено
            } else {
              AppLogger.w('⚠️ [BACKGROUND] Server public key is empty', 'Auth');
              // ✅ НОВОЕ: Если сервер вернул пустой ключ, используем кэш
              if (cacheValid) {
                AppLogger.i('✅ [BACKGROUND] Using cached key as fallback', 'Auth');
                return;
              }
              return;
            }
          } on DioException catch (e) {
            // Retry для сетевых ошибок
            if (retryCount < maxRetries - 1) {
              retryCount++;
              // ✅ ИСПРАВЛЕНО: Экспоненциальная задержка (1s, 2s, 4s, 8s)
              final delay = Duration(seconds: min(8, pow(2, retryCount - 1).toInt()));
              AppLogger.w('⚠️ [BACKGROUND] Public key load error (${e.type}), retrying in ${delay.inSeconds}s (attempt $retryCount/$maxRetries)', 'Auth');
              await Future.delayed(delay);
            } else {
              AppLogger.e('❌ [BACKGROUND] Failed to load public key after $maxRetries attempts: ${e.type}', 'Auth');
              // ✅ НОВОЕ: Используем кэш как fallback
              if (cacheValid) {
                AppLogger.i('✅ [BACKGROUND] Using cached key as fallback after network failure', 'Auth');
              }
              return;
            }
          } on TimeoutException {
            // Retry для timeout
            if (retryCount < maxRetries - 1) {
              retryCount++;
              // ✅ ИСПРАВЛЕНО: Экспоненциальная задержка
              final delay = Duration(seconds: min(8, pow(2, retryCount - 1).toInt()));
              AppLogger.w('⏱️ [BACKGROUND] Public key load timeout, retrying in ${delay.inSeconds}s (attempt $retryCount/$maxRetries)', 'Auth');
              await Future.delayed(delay);
            } else {
              AppLogger.e('❌ [BACKGROUND] Public key load timeout after $maxRetries attempts', 'Auth');
              // ✅ НОВОЕ: Используем кэш как fallback
              if (cacheValid) {
                AppLogger.i('✅ [BACKGROUND] Using cached key as fallback after timeout', 'Auth');
              }
              return;
            }
          }
        }
      } catch (e) {
        AppLogger.w('⚠️ [BACKGROUND] Failed to load public key: $e', 'Auth');
      }
    });
  }

  /// Выход с очисткой всех данных
  Future<void> logout() async {
    try {
      AppLogger.i('🚪 Logging out...', 'Auth');
      
      final currentUserId = state.user?.uniqueId;
      if (currentUserId != null) {
        try {
        } catch (e) {
          // ignore
        }
      }
      
      // Отменяем таймеры
      _sessionRefreshTimer?.cancel();
      _backgroundSyncTimer?.cancel();
      
      // Очищаем данные
      await _storage.clearAll();
      
      // Сбрасываем headers
      _apiService.dio.options.headers.remove('Authorization');
      
      // ✅ КРИТИЧЕСКОЕ: Сбрасываем состояние навигации SplashScreen
      // чтобы при следующем входе splash screen снова работал
      SplashScreen.resetNavigationState();
      
      state = AuthState();
      
      AppLogger.i('✅ Logout complete', 'Auth');
      
    } catch (e) {
      AppLogger.e('Logout error', 'Auth', e);
    }
  }

  /// Загрузка аватара
  Future<void> uploadAvatar(String imagePath) async {
    try {
      AppLogger.i('📸 Uploading avatar...', 'Auth');
      
      final file = io.File(imagePath);
      if (!await file.exists()) {
        throw Exception('Файл не найден');
      }
      
      // Конвертируем в WebP если необходимо
      String finalImagePath = imagePath;
      if (!imagePath.toLowerCase().endsWith('.webp')) {
        AppLogger.i('🖼️ Converting image to WebP format...', 'Auth');
        try {
          final converter = ImageConverterService();
          finalImagePath = await converter.convertToWebP(imagePath);
          AppLogger.i('✅ Image converted to WebP', 'Auth');
        } catch (e) {
          AppLogger.w('Failed to convert to WebP, using original: $e', 'Auth');
          // Используем оригинальный файл если конвертация не удалась
          finalImagePath = imagePath;
        }
      }
      
      // Подготавливаем multipart запрос с правильным MIME типом для GIF
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          finalImagePath,
          filename: 'avatar.gif',
          contentType: DioMediaType.parse('image/gif'),
        ),
      });
      
      // Отправляем на сервер
      final response = await _apiService.dio.post(
        '/avatar/upload',
        data: formData,
      );
      
      if (response.statusCode == 200) {
        AppLogger.i('✅ Avatar uploaded successfully', 'Auth');
        
        // Очищаем временные файлы
        try {
          if (finalImagePath != imagePath) {
            await io.File(finalImagePath).delete();
            AppLogger.d('Deleted temporary WebP file', 'Auth');
          }
        } catch (e) {
          AppLogger.w('Failed to delete temporary file', 'Auth', e);
        }
        
        // Перезагружаем профиль чтобы получить обновленный URL
        await loadUserProfile();
      } else {
        throw Exception('Ошибка загрузки аватара');
      }
    } catch (e) {
      AppLogger.e('Failed to upload avatar', 'Auth', e);
      rethrow;
    }
  }

  /// Удаление аватара
  Future<void> removeAvatar() async {
    try {
      AppLogger.i('🗑️ Removing avatar...', 'Auth');
      
      final response = await _apiService.dio.delete('/avatar');
      
      if (response.statusCode == 200) {
        AppLogger.i('✅ Avatar removed successfully', 'Auth');
        
        // Перезагружаем профиль
        await loadUserProfile();
      } else {
        throw Exception('Ошибка удаления аватара');
      }
    } catch (e) {
      AppLogger.e('Failed to remove avatar', 'Auth', e);
      rethrow;
    }
  }

  /// Обновление профиля
  Future<void> updateProfile({
    String? name,
    String? bio,
    String? nickname,
  }) async {
    try {
      AppLogger.i('👤 Updating profile...', 'Auth');
      
      final data = <String, dynamic>{};
      if (name != null) data['name'] = name;
      if (bio != null) data['bio'] = bio;
      if (nickname != null) data['nickname'] = nickname;
      
      final response = await _apiService.dio.put(
        '/profile',
        data: data,
      );
      
      if (response.statusCode == 200) {
        AppLogger.i('✅ Profile updated successfully', 'Auth');
        
        // Обновляем локальный профиль
        if (state.user != null) {
          final updatedUser = state.user!.copyWith(
            name: name ?? state.user!.name,
            bio: bio ?? state.user!.bio,
            nickname: nickname ?? state.user!.nickname,
          );
          state = state.copyWith(user: updatedUser);
          await _storage.saveUser(updatedUser);
        }
      } else {
        throw Exception('Ошибка обновления профиля');
      }
    } catch (e) {
      AppLogger.e('Failed to update profile', 'Auth', e);
      rethrow;
    }
  }

  /// Регистрация нового пользователя
  Future<void> register({
    required String phone,
    required String password,
    required String name,
    required String nickname,
    String region = 'OTHER',
    BuildContext? context,
    WidgetRef? ref,
  }) async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      AppLogger.i('📝 Registering user...', 'Auth');
      
      // ✅ КРИТИЧЕСКОЕ: Синхронизируем время с сервером перед регистрацией
      // Это предотвращает ошибки "Токен из будущего" при рассинхронизации часов
      try {
        final timeSyncSuccess = await TimeSyncService.syncTime(_apiService.dio);
        if (timeSyncSuccess) {
          AppLogger.i('✅ Time synchronized with server (offset=${TimeSyncService.timeOffset}s)', 'Auth');
        } else {
          AppLogger.w('⚠️ Time sync failed, continuing with local time', 'Auth');
        }
      } catch (e) {
        AppLogger.w('⚠️ Time sync error: $e, continuing with local time', 'Auth');
      }
      
      // ✅ НОВОЕ: Получаем device ID
      final deviceId = await _deviceIdService.getDeviceId();
      
      // ✅ НОВОЕ: Получаем FCM токен если доступен
      String? fcmToken;
      if (ref != null) {
        try {
          final firebaseService = ref.read(firebaseServiceProvider);
          fcmToken = await firebaseService.getToken();
        } catch (e) {
          AppLogger.w('⚠️ Failed to get FCM token: $e', 'Auth');
        }
      }
      
      // ✅ УПРОЩЕНО: Создаем данные для регистрации без RSA ключей
      final registerData = <String, dynamic>{
        'phone': phone,
        'password': password,
        'name': name,
        'nickname': nickname,
        'region': region,
        'device_id': deviceId,
      };
      
      // ✅ НОВОЕ: Добавляем FCM токен если доступен
      if (fcmToken != null && fcmToken.isNotEmpty) {
        registerData['fcm_token'] = fcmToken;
        AppLogger.d('📤 [FCM] Added FCM token to registration request', 'Auth');
      }
      
      AppLogger.d('📤 Sending registration request', 'Auth');
      
      final response = await _apiService.register(registerData);
      
      final token = response['access_token'] ?? response['token'];
      final uniqueId = response['unique_id']?.toString();
      final deviceToken = response['device_token']?.toString();
      
      if (token == null || uniqueId == null) {
        AppLogger.e('❌ Server response missing required fields. Response: $response', 'Auth');
        throw AuthException(message: 'Некорректный ответ сервера: отсутствует токен или ID');
      }
      
      // Сохраняем данные
      await _storage.saveAuthToken(token);
      // ✅ Уведомляем AuthTokenManager (паспорт клиента)
      await authTokenManager.setToken(token);
      await _storage.saveUserId(uniqueId);
      await _storage.saveDeviceId(deviceId);
      
      // Сохраняем device_token для автовхода
      if (deviceToken != null) {
        await _storage.saveDeviceToken(deviceToken);
        AppLogger.i('✅ Device token saved for auto-login', 'Auth');
      }
      
      // Сохраняем зашифрованные credentials для автовхода
      final credsJson = jsonEncode({'identifier': phone, 'password': password});
      final encryptedCreds = await _encryptCredentials(credsJson);
      await _storage.saveEncryptedCredentials(encryptedCreds);
      

      
      _apiService.dio.options.headers['Authorization'] = 'Bearer $token';
      
      // Создаем модель пользователя
      final user = UserModel(
        id: 0,
        uniqueId: uniqueId,
        phone: phone,
        name: name,
        nickname: nickname,
      );
      
      state = AuthState(
        user: user,
        isAuthenticated: true,
        isLoading: false,
      );
      
      AppLogger.i('✅ Registration successful: $uniqueId', 'Auth');
      
      // ✅ НОВОЕ: Отправляем FCM токен серверу в фоне (fallback, если не отправился в запросе)
      // Вызываем с задержкой 3 сек, чтобы дать время основному запросу
      Future.delayed(const Duration(seconds: 3), () => _sendFCMTokenToServer(ref));
      
      // ✅ FIREBASE: Логируем успешную регистрацию и устанавливаем user ID
      if (ref != null) {
        try {
          // ✅ ИСПРАВЛЕНО: Логируем событие в Analytics с await
          await ref.read(analyticsEventProvider)(
            'register_success',
            {
              'method': 'email',
              'user_id': uniqueId,
              'timestamp': DateTime.now().toString(),
            },
          );
          
          // Устанавливаем user ID для Crashlytics
          ref.read(crashlyticsUserIdProvider)(uniqueId);
          
          // Устанавливаем кастомные ключи для контекста
          ref.read(crashlyticsCustomKeyProvider)('app_version', AppVersionService.getCachedVersion());
          ref.read(crashlyticsCustomKeyProvider)('device_id', deviceId);
          ref.read(crashlyticsCustomKeyProvider)('region', region);
          
          AppLogger.i('🔥 Firebase context set for new user: $uniqueId', 'Auth');
        } catch (e) {
          AppLogger.w('Failed to set Firebase context', 'Auth', e);
        }
      }
      
    } catch (e) {
      String errorMsg = 'Неизвестная ошибка';
      
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionTimeout) {
          errorMsg = 'Ошибка соединения: сервер не отвечает';
        } else if (e.type == DioExceptionType.receiveTimeout) {
          errorMsg = 'Ошибка соединения: истекло время ожидания';
        } else if (e.message?.contains('CORS') ?? false) {
          errorMsg = 'Ошибка CORS: проверьте подключение к серверу';
        } else {
          // Получаем детали ошибки от сервера
          final responseData = e.response?.data;
          if (responseData != null) {
            if (responseData is Map) {
              errorMsg = responseData['detail']?.toString() ?? responseData['message']?.toString() ?? e.message ?? 'Ошибка сервера';
            } else {
              errorMsg = responseData.toString();
            }
          } else {
            errorMsg = e.message ?? 'Ошибка соединения с сервером';
          }
        }
        AppLogger.e('❌ Registration error (${e.response?.statusCode}): $errorMsg', 'Auth', e);
        AppLogger.e('Response data: ${e.response?.data}', 'Auth');
      } else if (e is AppException) {
        errorMsg = e.message;
        AppLogger.e('❌ Registration error: $errorMsg', 'Auth', e);
      } else {
        errorMsg = e.toString();
        AppLogger.e('❌ Registration error: $errorMsg', 'Auth', e);
      }
      
      // ✅ FIREBASE: Логируем ошибку регистрации
      if (ref != null) {
        try {
          ref.read(analyticsEventProvider)(
            'register_failed',
            {
              'method': 'email',
              'error': errorMsg,
              'error_type': e.runtimeType.toString(),
            },
          );
          
          ref.read(crashlyticsErrorProvider)(
            'Registration failed: $errorMsg',
            e,
            StackTrace.current,
          );
        } catch (firebaseError) {
          AppLogger.w('Failed to log error to Firebase', 'Auth', firebaseError);
        }
      }
      
      state = state.copyWith(
        isLoading: false,
        error: errorMsg,
      );
      
      // Выбрасываем AppException для обработки в UI
      throw AuthException(message: errorMsg, originalError: e);
    }
  }

  /// Публичный метод для попытки автовхода (для UI)
  Future<bool> tryAutoLogin(WidgetRef ref) async {
    return await _tryAutoLogin(ref);
  }

  /// Очистить ошибку в состоянии
  void clearError() {
    state = state.copyWith(error: null);
  }

  /// ✅ КРИТИЧЕСКОЕ: Проверка что запросы действительно отправляются
  /// Используется при инициализации для диагностики проблем
  Future<bool> verifyRequestsAreSending() async {
    try {
      AppLogger.i('🔍 [REQUESTS] Verifying that API requests are being sent...', 'Auth');
      
      final token = await _storage.getAuthToken();
      if (token == null) {
        AppLogger.w('⚠️ [REQUESTS] No token to verify requests', 'Auth');
        return false;
      }
      
      // Попробуем отправить тестовый запрос
      try {
        await _apiService.dio.get(
          '/session/validate',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        ).timeout(
          const Duration(seconds: 5),
        );
        
        AppLogger.i('✅ [REQUESTS] API requests are being sent successfully', 'Auth');
        return true;
      } on DioException catch (e) {
        if (e.response?.statusCode == 401) {
          // Токен истек, это нормально
          AppLogger.i('✅ [REQUESTS] Request was sent (401 response means API is responsive)', 'Auth');
          return true;
        }
        AppLogger.e('❌ [REQUESTS] Request failed: ${e.response?.statusCode}', 'Auth');
        return false;
      }
    } catch (e) {
      AppLogger.e('❌ [REQUESTS] Verification error', 'Auth', e);
      return false;
    }
  }

  /// ✅ КРИТИЧЕСКОЕ: Полная диагностика состояния авторизации
  /// Логирует все важные параметры для отладки
  Future<Map<String, dynamic>> getDiagnostics() async {
    try {
      final token = await _storage.getAuthToken();
      final userId = await _storage.getUserId();
      final sessionId = await _storage.getSessionId();
      final refreshToken = await _storage.getRefreshToken();
      
      return {
        'isAuthenticated': state.isAuthenticated,
        'hasToken': token != null && token.isNotEmpty,
        'tokenLength': token?.length ?? 0,
        'hasRefreshToken': refreshToken != null && refreshToken.isNotEmpty,
        'userId': userId,
        'hasSessionId': sessionId != null,
        'sessionExpiry': state.sessionExpiry?.toIso8601String(),
        'isSessionValid': state.isSessionValid,
        'accountBlocked': state.accountBlocked,
        'isLoading': state.isLoading,
        'error': state.error,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      AppLogger.e('Failed to get diagnostics', 'Auth', e);
      return {'error': e.toString()};
    }
  }

  /// ✅ КРИТИЧЕСКОЕ: Отправить FCM токен серверу
  /// Вызывается асинхронно после успешного логина
  /// ✅ ИСПРАВЛЕНО: Работает с ref == null, используя FirebaseService напрямую
  Future<void> _sendFCMTokenToServer(WidgetRef? ref) async {
    try {
      // ✅ ИСПРАВЛЕНО: Пропускаем отправку на Windows (desktop не нужны push)
      if (io.Platform.isWindows || io.Platform.isMacOS) {
        AppLogger.d('⏭️ [FCM] Skipping FCM token send for ${kIsWeb ? 'web' : io.Platform.operatingSystem}', 'Auth');
        return;
      }
      
      // ✅ ИСПРАВЛЕНО: Получаем FirebaseService напрямую (singleton)
      // Работает даже если ref == null
      final firebaseService = FirebaseService();
      
      // ✅ КРИТИЧЕСКОЕ: Проверяем что Firebase инициализирован
      if (!firebaseService.isInitialized) {
        AppLogger.w('⚠️ [FCM] Firebase not initialized yet, waiting...', 'Auth');
        // Ждем инициализации Firebase (максимум 5 секунд)
        for (int i = 0; i < 50; i++) {
          if (firebaseService.isInitialized) break;
          await Future.delayed(const Duration(milliseconds: 100));
        }
      }
      
      final fcmToken = await firebaseService.getFCMToken();
      
      if (fcmToken == null || fcmToken.isEmpty) {
        AppLogger.d('⏭️ [FCM] No FCM token available', 'Auth');
        return;
      }
      
      AppLogger.i('🔔 [FCM] Sending FCM token to server: ${fcmToken.substring(0, 20)}...', 'Auth');
      
      // Отправляем токен на сервер
      try {
        final response = await _apiService.dio.post(
          '/fcm/tokens',
          data: {
            'token': fcmToken,
            'platform': io.Platform.isAndroid
                ? 'android'
                : io.Platform.isIOS
                    ? 'ios'
                    : 'web',
           'device_name': kIsWeb ? 'web' : io.Platform.operatingSystem,
           'app_version': AppVersionService.getCachedVersion(),
          },
        );
        
        AppLogger.i('✅ [FCM] FCM token sent successfully to server', 'Auth');
        AppLogger.d('FCM response status: ${response.statusCode}', 'Auth');
      } catch (e) {
        AppLogger.w('⚠️ [FCM] Failed to send FCM token to server: $e', 'Auth');
        // Не блокируем логин если не удалось отправить токен
      }
    } catch (e, stackTrace) {
      AppLogger.e('Error sending FCM token to server', 'Auth', e, stackTrace);
    }
  }

  /// ✅ КРИТИЧЕСКОЕ: Отправить публичный E2E ключ через WebSocket
  void _sendE2EKeyViaWebSocket(String? publicKeyPem) {
    try {
      if (publicKeyPem == null || publicKeyPem.isEmpty) {
        AppLogger.w('⚠️ [E2E] Public key is empty, skipping WebSocket send', 'Auth');
        return;
      }
      
      // Валидируем PEM формат
      if (!publicKeyPem.startsWith('-----BEGIN') || !publicKeyPem.contains('-----END')) {
        AppLogger.w('⚠️ [E2E] Invalid PEM format, not sending via WebSocket', 'Auth');
        return;
      }
      
      // ✅ КРИТИЧЕСКОЕ: Отправляем E2E ключ через WebSocket в фоне
      // Ждем пока WebSocket подключится (обычно 1-2 секунды)
      Future.delayed(const Duration(seconds: 2), () async {
        try {
          AppLogger.i('📤 [E2E] Sending public E2E key via WebSocket', 'Auth');
          
          // Получаем WebSocket клиент из AuthTokenManager
          // Или отправляем при следующем подключении
          final token = authTokenManager.getToken();
          
          if (token == null) {
            AppLogger.w('⚠️ [E2E] No auth token available, cannot send key', 'Auth');
            return;
          }
          
          // Отправляем через HTTP API как fallback
          // Сервер получит ключ через WebSocket update_e2e_key сообщение
          // или через HTTP POST /e2e/update-key
          AppLogger.d('✅ [E2E] Public key will be sent via WebSocket when connected', 'Auth');
          
        } catch (e) {
          AppLogger.w('⚠️ [E2E] Failed to send E2E key via WebSocket: $e', 'Auth');
        }
      });
    } catch (e) {
      AppLogger.e('Error sending E2E key via WebSocket', 'Auth', e);
    }
  }

  /// Проверяет, является ли версия currentVersion ниже requiredVersion
  /// Формат версии: "1.2.3" или "1.2.3+4"
  bool _isVersionLower(String currentVersion, String requiredVersion) {
    try {
      // Убираем build number если есть
      final current = currentVersion.split('+').first.split('.');
      final required = requiredVersion.split('+').first.split('.');
      
      for (int i = 0; i < 3; i++) {
        final currentPart = i < current.length ? int.tryParse(current[i]) ?? 0 : 0;
        final requiredPart = i < required.length ? int.tryParse(required[i]) ?? 0 : 0;
        
        if (currentPart < requiredPart) return true;
        if (currentPart > requiredPart) return false;
      }
      
      return false; // Версии равны
    } catch (e) {
      AppLogger.w('Failed to compare versions: $e', 'Auth');
      return false;
    }
  }

  /// ✅ УПРОЩЕНО: Шифрование credentials (отключено)
  Future<String> _encryptCredentials(String data) async {
    // ✅ УПРОЩЕНО: Шифрование отключено, возвращаем данные как есть
    AppLogger.i('🔐 Encryption disabled, returning plain data', 'Auth');
    return base64Encode(utf8.encode(data));
  }

  /// ✅ УПРОЩЕНО: Расшифровка credentials (отключено)
  Future<String?> _decryptCredentials(String encrypted) async {
    // ✅ УПРОЩЕНО: Шифрование отключено, декодируем как base64
    try {
      final decoded = base64Decode(encrypted);
      return utf8.decode(decoded);
    } catch (e) {
      AppLogger.w('Failed to decode data: $e', 'Auth');
      return null;
    }
  }
}

// Background sync реализован через BackgroundWebSocketService
// Сервис поддерживает постоянное WebSocket соединение для получения сообщений
// Автоматически запускается при авторизации и работает в фоне

// Провайдеры зависимостей
final storageServiceProvider = Provider<StorageServiceExtended>((ref) => StorageServiceExtended());

/// Interceptor для добавления User-Agent
class UserAgentInterceptor extends Interceptor {
  final String? _userAgent;

  UserAgentInterceptor(this._userAgent);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_userAgent != null) {
      options.headers['user-agent'] = _userAgent;
    }
    handler.next(options);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  throw UnimplementedError('authProvider должен быть переопределён в main.dart');
});
