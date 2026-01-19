import 'package:dio/dio.dart';
import '../utils/logger.dart';
import 'api_core.dart';
import 'auth_api.dart';
import 'profile_api.dart';
import 'avatar_cache_service.dart';
import 'network_checker.dart';
import 'models/auth_request.dart';
import 'models/auth_response.dart';
import 'models/api_error.dart';
import 'user_blocking_api.dart';
import 'message_management_api.dart';
import 'device_management_api.dart';
import 'webrtc_api.dart';
import 'contact_search_api.dart';
import 'notification_settings_api.dart';
import '../../domain/services/storage_service.dart';

export 'models/auth_request.dart';
export 'models/auth_response.dart';
export 'models/api_error.dart';
export 'models/profile_models.dart';

/// Главный API менеджер - единая точка входа для всех API операций
class ApiManager {
  static const String _logTag = 'ApiManager';
  
  static final ApiManager _instance = ApiManager._internal();
  
  late ApiCore _apiCore;
  late AuthApi _authApi;
  late ProfileApi _profileApi;
  late AvatarCacheService _avatarCache;
  late NetworkChecker _networkChecker;
  late StorageServiceExtended _storage;
  late UserBlockingApi _userBlockingApi;
  late MessageManagementApi _messageManagementApi;
  late DeviceManagementApi _deviceManagementApi;
  late WebRtcApi _webrtcApi;
  late ContactSearchApi _contactSearchApi;
  late NotificationSettingsApi _notificationSettingsApi;
  
  bool _initialized = false;

  factory ApiManager() {
    return _instance;
  }

  ApiManager._internal();

  /// Инициализирует API менеджер
  /// Должен быть вызван при старте приложения
  Future<void> initialize() async {
    if (_initialized) {
      AppLogger.d('✅ ApiManager already initialized', _logTag);
      return;
    }

    try {
      AppLogger.i('🚀 Initializing ApiManager...', _logTag);

      // Инициализируем компоненты
      final dio = Dio();
      _apiCore = ApiCore(dio: dio);
      await _apiCore.initialize();

      _authApi = AuthApi(_apiCore);
      _avatarCache = AvatarCacheService();
      await _avatarCache.initialize();
      
      _profileApi = ProfileApi(
        apiCore: _apiCore,
        avatarCache: _avatarCache,
      );
      
      _networkChecker = NetworkChecker();
      _storage = StorageServiceExtended();

      // Инициализируем все дополнительные API
      _userBlockingApi = UserBlockingApi(apiCore: _apiCore);
      _messageManagementApi = MessageManagementApi(apiCore: _apiCore);
      _deviceManagementApi = DeviceManagementApi(apiCore: _apiCore);
      _webrtcApi = WebRtcApi(apiCore: _apiCore);
      _contactSearchApi = ContactSearchApi(apiCore: _apiCore);
      _notificationSettingsApi = NotificationSettingsApi(apiCore: _apiCore);

      _initialized = true;
      AppLogger.i('✅ ApiManager initialized successfully', _logTag);
    } catch (e) {
      AppLogger.e('❌ Failed to initialize ApiManager', _logTag, e);
      rethrow;
    }
  }

  /// Проверяет инициализирован ли менеджер
  bool get isInitialized => _initialized;

  /// Регистрирует нового пользователя
  Future<AuthResponse> register({
    required RegisterRequest request,
    Function(String message)? onStatusChanged,
  }) async {
    if (!_initialized) {
      throw StateError('ApiManager must be initialized first');
    }

    try {
      // Проверяем интернет
      final hasConnection = await _networkChecker.hasInternetConnection();
      if (!hasConnection) {
        onStatusChanged?.call('No internet connection');
        
        // Ждем восстановления интернета
        final restored = await _networkChecker.waitForConnection(
          onStatusChanged: onStatusChanged,
        );
        
        if (!restored) {
          throw ApiError(
            message: 'No internet connection',
            code: 'NETWORK_ERROR',
          );
        }
      }

      return await _authApi.register(
        request: request,
        onStatusChanged: onStatusChanged,
      );
    } catch (e) {
      AppLogger.e('Registration failed', _logTag, e);
      rethrow;
    }
  }

  /// Проверяет валидна ли текущая сессия
  Future<bool> isSessionValid() async {
    if (!_initialized) {
      throw StateError('ApiManager must be initialized first');
    }

    try {
      // Проверяем интернет
      final hasConnection = await _networkChecker.hasInternetConnection();
      if (!hasConnection) {
        AppLogger.w('No internet connection, cannot validate session', _logTag);
        return false;
      }

      await _authApi.validateSession();
      return true;
    } catch (e) {
      AppLogger.w('Session validation failed: $e', _logTag);
      return false;
    }
  }

  // Геттеры

  /// Проверяет инициализацию и выбрасывает понятную ошибку
  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError(
        'ApiManager is not initialized. Call apiManager.initialize() first. '
        'This usually happens when trying to use API before app initialization is complete.',
      );
    }
  }

  /// Получает API Core для прямого использования
  ApiCore get apiCore {
    _ensureInitialized();
    return _apiCore;
  }

  /// Получает Auth API
  AuthApi get authApi {
    _ensureInitialized();
    return _authApi;
  }

  /// Получает Profile API для работы с профилем, контактами и аватарами
  ProfileApi get profileApi {
    _ensureInitialized();
    return _profileApi;
  }

  /// Получает Avatar Cache Service
  AvatarCacheService get avatarCache {
    _ensureInitialized();
    return _avatarCache;
  }

  /// Получает Network Checker
  NetworkChecker get networkChecker {
    _ensureInitialized();
    return _networkChecker;
  }

  /// Получает User Blocking API
  UserBlockingApi get userBlockingApi {
    _ensureInitialized();
    return _userBlockingApi;
  }

  /// Получает Message Management API
  MessageManagementApi get messageManagementApi {
    _ensureInitialized();
    return _messageManagementApi;
  }

  /// Получает Device Management API
  DeviceManagementApi get deviceManagementApi {
    _ensureInitialized();
    return _deviceManagementApi;
  }

  /// Получает WebRTC API
  WebRtcApi get webrtcApi {
    _ensureInitialized();
    return _webrtcApi;
  }

  /// Получает Contact Search API
  ContactSearchApi get contactSearchApi {
    _ensureInitialized();
    return _contactSearchApi;
  }

  /// Получает Notification Settings API
  NotificationSettingsApi get notificationSettingsApi {
    _ensureInitialized();
    return _notificationSettingsApi;
  }

  /// Устанавливает CSRF токен
  void setCsrfToken(String? token) {
    _apiCore.setCsrfToken(token);
  }

  /// Получает текущий CSRF токен
  String? get csrfToken => _apiCore.getCsrfToken();

  /// Получает текущий токен авторизации
  Future<String?> get authToken async => await _storage.getAuthToken();

  /// Проверяет аутентифицирован ли пользователь
  Future<bool> get isAuthenticated async {
    final token = await _storage.getAuthToken();
    return token != null && token.isNotEmpty;
  }

  /// Очищает ресурсы
  void dispose() {
    // Ничего не нужно очищать
  }
}

/// Глобальный экземпляр API менеджера
final apiManager = ApiManager();
