import 'dart:async';
import '../utils/logger.dart';
import '../utils/token_validator.dart';
import '../../domain/services/storage_service.dart';

/// Менеджер для управления токеном авторизации
/// Хранит токен как паспорт клиента и уведомляет об изменениях
class AuthTokenManager {
  static const String _logTag = 'AuthTokenManager';
  
  static final AuthTokenManager _instance = AuthTokenManager._internal();
  
  String? _cachedToken;
  // Use StorageServiceExtended as single source of truth
  final StorageServiceExtended _storage = StorageServiceExtended();
  bool _initialized = false;
  
  // StreamController для уведомления об изменении токена
  final _tokenChangedController = StreamController<String?>.broadcast();
  
  factory AuthTokenManager() {
    return _instance;
  }
  
  AuthTokenManager._internal();
  
  /// Инициализирует менеджер
  Future<void> initialize() async {
    // Initialize storage and load token from secure storage
    try {
      _cachedToken = await _storage.getAuthToken();
      if (_cachedToken != null && _cachedToken!.isNotEmpty) {
        // ✅ КРИТИЧЕСКОЕ: Валидируем JWT токен
        if (!TokenValidator.validateJWTForAuth(_cachedToken, context: 'initialize')) {
          // Очищаем неправильный токен
          _cachedToken = null;
          await _storage.clearSession();
          AppLogger.i('🗑️ Cleared invalid token from storage', _logTag);
        } else {
          AppLogger.i('✅ Token loaded from StorageService', _logTag);
        }
      }
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load token from StorageService', _logTag, e, stackTrace);
    }
    _initialized = true;
    AppLogger.i('🔑 AuthTokenManager initialized${_cachedToken != null ? ' with cached token' : ' (no token found)'}', _logTag);
  }
  
  /// Проверяет инициализирован ли менеджер
  bool isInitialized() {
    return _initialized;
  }
  
  /// Сохраняет токен и уведомляет подписчиков
  Future<void> setToken(String token) async {
    // Если менеджер не инициализирован - инициализируем его
    if (!_initialized) {
      AppLogger.w('⚠️ AuthTokenManager not initialized, initializing now...', _logTag);
      await initialize();
    }
    
    // ✅ КРИТИЧЕСКОЕ: Валидируем JWT токен перед сохранением
    if (!TokenValidator.validateJWTForAuth(token, context: 'setToken')) {
      throw Exception('Invalid JWT token format');
    }
    
    try {
      await _storage.saveAuthToken(token);
      _cachedToken = token;
    } catch (e) {
      AppLogger.e('Failed to save token to StorageService', _logTag, e);
      rethrow;
    }
    AppLogger.i('✅ Token saved and cached', _logTag);
    _tokenChangedController.add(token);
  }
  
  /// Получает текущий токен (из кэша)
  String? getToken() {
    return _cachedToken;
  }
  
  /// Проверяет есть ли токен
  bool hasToken() {
    return _cachedToken != null && _cachedToken!.isNotEmpty;
  }
  
  /// Ждет пока токен будет установлен
  /// Возвращает токен если он уже есть или ждет события об изменении
  Future<String?> waitForToken({Duration timeout = const Duration(seconds: 10)}) async {
    if (hasToken()) {
      return _cachedToken;
    }
    
    AppLogger.w('⏳ Waiting for token...', _logTag);
    
    try {
      final token = await _tokenChangedController.stream
          .where((t) => t != null && t.isNotEmpty)
          .first
          .timeout(timeout);
      
      AppLogger.i('✅ Token received via stream', _logTag);
      return token;
    } on TimeoutException {
      AppLogger.e('❌ Token wait timeout', _logTag);
      return null;
    }
  }
  
  /// Очищает токен
  Future<void> clearToken() async {
    try {
      await _storage.clearSession();
    } catch (e) {
      AppLogger.e('Failed to clear token via StorageService', _logTag, e);
    }
    _cachedToken = null;
    AppLogger.i('🗑️ Token cleared', _logTag);
    _tokenChangedController.add(null);
  }
  
  /// Получает поток изменений токена
  Stream<String?> get tokenStream => _tokenChangedController.stream;
  
  /// Очищает ресурсы
  void dispose() {
    _tokenChangedController.close();
  }
}

/// Глобальный экземпляр менеджера токенов
final authTokenManager = AuthTokenManager();
