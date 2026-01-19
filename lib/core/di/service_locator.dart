import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/api_service.dart';
import '../socket/mhp2_socket_service.dart';
import '../socket/socket_state.dart';
import '../../data/local/isar/isar_service.dart';
import '../../data/local/isar/isar_message_storage_service.dart';
import '../../domain/services/storage_service.dart';
import '../../domain/services/webrtc_service.dart';
import '../../features/notifications/services/native_notification_service.dart';
import '../../config.dart';
import '../utils/logger.dart';
import '../services/auth_token_manager.dart';
import '../services/app_version_service.dart';
import '../services/user_agent_service.dart';
import '../navigation/navigation_service.dart';
import '../notifications/notification_service.dart';
// E2E Service удален - используется MLS через Rust bridge

/// Централизованный Service Locator для Dependency Injection
/// Управляет созданием и жизненным циклом всех сервисов приложения
class ServiceLocator {
  static final ServiceLocator _instance = ServiceLocator._internal();
  factory ServiceLocator() => _instance;
  ServiceLocator._internal();
  
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;
  
  // Сервисы
  late final Dio _dio;
  late final ApiService _apiService;
  late final MHP2SocketService _socketService;
  late final IsarMessageStorageService _messageStorageService;
  late final StorageServiceExtended _storageService;
  late final WebRTCService _webrtcService;
  NativeNotificationService? _nativeNotificationService;
  late final NavigationService navigationService = NavigationService();
  late final NotificationService notificationService = NotificationService();
  // E2E Service удален - используется MLS через Rust bridge
  // late final E2EService e2eService = E2EService();
  
  // Геттеры для сервисов
  Dio get dio => _dio;
  ApiService get apiService => _apiService;
  MHP2SocketService get socketService => _socketService;
  IsarMessageStorageService get messageStorageService => _messageStorageService;
  StorageServiceExtended get storageService => _storageService;
  WebRTCService get webrtcService => _webrtcService;
  NativeNotificationService? get nativeNotificationService => _nativeNotificationService;
  
  /// Инициализация всех сервисов
  Future<void> initialize({
    NativeNotificationService? nativeNotificationService,
  }) async {
    if (_isInitialized) {
      AppLogger.w('ServiceLocator already initialized', 'DI');
      return;
    }
    
    try {
      AppLogger.i('🔧 Initializing ServiceLocator...', 'DI');
      
      // 1. Storage Service
      _storageService = StorageServiceExtended();
      AppLogger.d('✅ StorageService created', 'DI');
      
      // 2. Dio с interceptors
      _dio = await _createDio();
      AppLogger.d('✅ Dio created with interceptors', 'DI');
      
      // 3. API Service
      _apiService = ApiService(_dio);
      AppLogger.d('✅ ApiService created', 'DI');
      
      // 4. MHP2 Socket Service
      _socketService = MHP2SocketService.instance;
      AppLogger.d('✅ MHP2SocketService initialized', 'DI');
      
      // 5. Isar Database
      await IsarService.instance.initialize();
      AppLogger.d('✅ Isar database initialized', 'DI');
      
      // 6. Message Storage Service (Isar)
      _messageStorageService = IsarMessageStorageService();
      await _messageStorageService.init();
      AppLogger.d('✅ IsarMessageStorageService initialized', 'DI');
      
      // 7. WebRTC Service
      _webrtcService = WebRTCService();
      AppLogger.d('✅ WebRTCService created', 'DI');
      
      // 8. Native Notification Service (опционально)
      _nativeNotificationService = nativeNotificationService;
      
      _isInitialized = true;
      AppLogger.i('✅ ServiceLocator initialized successfully', 'DI');
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ ServiceLocator initialization failed', 'DI', e, stackTrace);
      rethrow;
    }
  }
  
  /// Создание Dio с interceptors
  Future<Dio> _createDio() async {
    final dio = Dio(BaseOptions(
      baseUrl: AppConfig.httpBase,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
    ));
    
    // Добавляем auth interceptor
    dio.interceptors.add(_createAuthInterceptor());
    
    // Добавляем User-Agent interceptor
    await _addUserAgentInterceptor(dio);
    
    AppLogger.lifecycle('✅ API client initialized with auth interceptor (${AppConfig.httpBase})');
    
    return dio;
  }
  
  /// Создание auth interceptor
  QueuedInterceptorsWrapper _createAuthInterceptor() {
    return QueuedInterceptorsWrapper(
      onRequest: (options, handler) async {
        try {
          
          final isPublicEndpoint = _isPublicEndpoint(options.path);
          
          if (isPublicEndpoint) {
            return handler.next(options);
          }
          
          var token = authTokenManager.getToken();
          
          if (token == null || token.isEmpty) {
            AppLogger.d('⏳ No token in cache for ${options.path}, attempting to load...', 'DI');
            
            try {
              token = await authTokenManager.waitForToken(
                timeout: const Duration(seconds: 15),
              );
            } catch (e) {
              AppLogger.e('❌ Token wait error: $e', 'DI');
            }
            
            if (token == null || token.isEmpty) {
              AppLogger.e('❌ AUTHORIZATION REQUIRED: No token for ${options.path}', 'DI');
              throw DioException(
                requestOptions: options,
                error: 'Authorization required - no token',
                type: DioExceptionType.badResponse,
                response: Response(
                  requestOptions: options,
                  statusCode: 401,
                  data: {
                    'ok': false,
                    'error': {
                      'code': 401,
                      'message': 'Authorization required'
                    }
                  },
                ),
              );
            }
          }
          
          options.headers['Authorization'] = 'Bearer $token';
          AppLogger.d('✅ [INTERCEPTOR] Token added for ${options.path}', 'DI');
          
        } catch (e) {
          if (e is DioException) {
            rethrow;
          }
          AppLogger.e('❌ [INTERCEPTOR] Error: $e', 'DI');
          throw DioException(
            requestOptions: options,
            error: 'Auth interceptor error: $e',
            type: DioExceptionType.unknown,
          );
        }
        
        return handler.next(options);
      },
      onError: (error, handler) async {
        await _handleDioError(error);
        return handler.next(error);
      },
    );
  }
  
  /// Проверка публичного эндпоинта
  bool _isPublicEndpoint(String path) {
    return path.contains('/login') || 
           path.contains('/register') ||
           path.contains('/public_key') ||
           path.contains('/encryption_public_key') ||
           path.contains('/session/validate') ||
           path.contains('/time/sync');
  }
  
  /// Обработка ошибок Dio
  Future<void> _handleDioError(DioException error) async {
    // Обработка 401
    if (error.response?.statusCode == 401) {
      AppLogger.e('❌ [AUTH] 401 Error', 'DI');
      // Логика очистки данных при 401
    }
    
    // Обработка 429/403 (rate limiting)
    if (error.response?.statusCode == 429 || error.response?.statusCode == 403) {
      AppLogger.e('🚫 [RATE_LIMIT] Request blocked', 'DI');
    }
  }
  
  /// Добавление User-Agent interceptor
  Future<void> _addUserAgentInterceptor(Dio dio) async {
    try {
      final userAgent = await UserAgentService.getUserAgent();
      dio.options.headers['user-agent'] = userAgent;
      AppLogger.i('✅ User-Agent set: $userAgent', 'DI');
    } catch (e) {
      final fallbackUA = 'MVP/${AppVersionService.getCachedVersion() ?? "1.0.0"}';
      dio.options.headers['user-agent'] = fallbackUA;
      AppLogger.w('⚠️ Using fallback User-Agent: $fallbackUA', 'DI', e);
    }
  }
  
  /// Получение overrides для ProviderScope
  List<Override> getProviderOverrides() {
    return [
      apiServiceProvider.overrideWithValue(_apiService),
      socketServiceProvider.overrideWithValue(_socketService),
      storageServiceProvider.overrideWithValue(_storageService),
      messageStorageServiceProvider.overrideWithValue(_messageStorageService),
      webrtcServiceProvider.overrideWithValue(_webrtcService),
    ];
  }
  
  /// Очистка ресурсов
  Future<void> dispose() async {
    try {
      await _socketService.disconnect();
      _dio.close();
      _isInitialized = false;
      AppLogger.i('✅ ServiceLocator disposed', 'DI');
    } catch (e) {
      AppLogger.e('❌ Error disposing ServiceLocator', 'DI', e);
    }
  }
}

/// Глобальный экземпляр ServiceLocator
final serviceLocator = ServiceLocator();

// ============ Провайдеры для Riverpod ============

/// Провайдер ApiService
final apiServiceProvider = Provider<ApiService>((ref) {
  return serviceLocator.apiService;
});

/// Провайдер MHP2SocketService
final socketServiceProvider = Provider<MHP2SocketService>((ref) {
  return serviceLocator.socketService;
});

/// Провайдер StorageService
final storageServiceProvider = Provider<StorageServiceExtended>((ref) {
  return serviceLocator.storageService;
});

/// Провайдер IsarMessageStorageService
final messageStorageServiceProvider = Provider<IsarMessageStorageService>((ref) {
  return serviceLocator.messageStorageService;
});

/// Провайдер WebRTCService
final webrtcServiceProvider = Provider<WebRTCService>((ref) {
  return serviceLocator.webrtcService;
});

/// Провайдер SocketIOService (алиас)
final websocketServiceProvider = Provider<MHP2SocketService>((ref) {
  return serviceLocator.socketService;
});

/// Провайдер SocketIOClient (deprecated, используйте socketServiceProvider)
@Deprecated('Используйте socketServiceProvider вместо websocketClientProvider')
final websocketClientProvider = Provider<MHP2SocketService>((ref) {
  return serviceLocator.socketService;
});

/// Провайдер NativeNotificationService
final nativeNotificationServiceProvider = Provider<NativeNotificationService?>((ref) {
  return serviceLocator.nativeNotificationService;
});

/// Провайдер NavigationService
final navigationServiceProvider = Provider<NavigationService>((ref) {
  return serviceLocator.navigationService;
});

/// Провайдер NotificationService
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return serviceLocator.notificationService;
});

// ============ MHP2 Socket.IO Провайдеры ============

/// Провайдер состояния MHP2 Socket.IO
final mhp2SocketStateProvider = StreamProvider<SocketState>((ref) {
  final service = ref.watch(socketServiceProvider);
  return service.stateStream;
});

/// Провайдер текущего состояния MHP2 Socket.IO (синхронный)
final currentMhp2SocketStateProvider = Provider<SocketState>((ref) {
  final service = ref.watch(socketServiceProvider);
  return service.currentState;
});

/// Провайдер для входящих сообщений MHP2
final mhp2SocketMessagesProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final service = ref.watch(socketServiceProvider);
  return service.messageStream;
});

/// Провайдер для событий MHP2 сокета
final mhp2SocketEventsProvider = StreamProvider<SocketEvent>((ref) {
  final service = ref.watch(socketServiceProvider);
  return service.eventStream;
});

/// Провайдер для проверки подключения MHP2
final isMhp2SocketConnectedProvider = Provider<bool>((ref) {
  final state = ref.watch(currentMhp2SocketStateProvider);
  return state.isConnected;
});

/// Провайдер для проверки аутентификации MHP2
final isMhp2SocketAuthenticatedProvider = Provider<bool>((ref) {
  final state = ref.watch(currentMhp2SocketStateProvider);
  return state.isAuthenticated;
});

/// Провайдер для проверки возможности отправки сообщений MHP2
final canSendMhp2SocketMessagesProvider = Provider<bool>((ref) {
  final state = ref.watch(currentMhp2SocketStateProvider);
  return state.canSendMessages;
});

// E2E Service Provider удален - используется MLS через Rust bridge
// final e2eServiceProvider = Provider<E2EService>((ref) {
//   return serviceLocator.e2eService;
// });