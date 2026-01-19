import 'package:dio/dio.dart';
import '../utils/logger.dart';
import '../utils/token_validator.dart';
import 'api_config.dart';
import 'network_checker.dart';
import 'models/api_error.dart';
import '../../config_fallback.dart';

/// Базовый API клиент с поддержкой retry и обработкой ошибок
class ApiCore {
  static const String _logTag = 'ApiCore';
  
  final Dio _dio;
  final NetworkChecker _networkChecker;
  
  String? _authToken;
  String? _csrfToken;  // ✅ CSRF токен для защиты от CSRF атак

  ApiCore({
    required Dio dio,
    NetworkChecker? networkChecker,
  })  : _dio = dio,
        _networkChecker = networkChecker ?? NetworkChecker();

  /// Инициализирует API клиент
  Future<void> initialize() async {
    _configuredio();
    AppLogger.i('✅ ApiCore initialized', _logTag);
  }

  /// Конфигурирует Dio
  void _configuredio() {
    _dio.options = BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      contentType: 'application/json',
      headers: {
        'Accept': 'application/json',
      },
    );

    // Добавляем interceptor для логирования
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          AppLogger.d(
            '📤 ${options.method} ${options.path}',
            _logTag,
          );
          AppLogger.d(
            '🔗 Base URL: ${options.baseUrl}',
            _logTag,
          );
          return handler.next(options);
        },
        onResponse: (response, handler) {
          AppLogger.d(
            '📥 ${response.statusCode} ${response.requestOptions.path}',
            _logTag,
          );

          // Проверяем на null данные в ответе
          if (response.data == null) {
            AppLogger.w(
              '⚠️ API returned null data for ${response.requestOptions.method} ${response.requestOptions.path}',
              _logTag,
            );
          }

          return handler.next(response);
        },
        onError: (error, handler) {
          AppLogger.e(
            '❌ ${error.requestOptions.method} ${error.requestOptions.path}: ${error.message}',
            _logTag,
          );

          // Fallback logic moved to _executeWithRetry for per-request server switching

          return handler.next(error);
        },
      ),
    );
  }

  /// Устанавливает токен авторизации
  void setAuthToken(String? token) {
    if (token != null && token.isNotEmpty) {
      // ✅ КРИТИЧЕСКОЕ: Валидируем JWT токен
      if (!TokenValidator.validateJWTForAuth(token, context: 'setAuthToken')) {
        throw Exception('Invalid JWT token format');
      }
    }

    _authToken = token;
    if (token != null && token.isNotEmpty) {
      _dio.options.headers['Authorization'] = 'Bearer $token';
    } else {
      _dio.options.headers.remove('Authorization');
    }
  }

  /// Устанавливает CSRF токен для защиты от CSRF атак
  void setCsrfToken(String? token) {
    _csrfToken = token;
    if (token != null && token.isNotEmpty) {
      _dio.options.headers['X-CSRF-Token'] = token;
    } else {
      _dio.options.headers.remove('X-CSRF-Token');
    }
  }

  /// Получает текущий токен
  String? getAuthToken() => _authToken;

  /// Получает текущий CSRF токен
  String? getCsrfToken() => _csrfToken;

  /// Получает Dio клиент для прямого использования (например для multipart запросов)
  Dio getDio() => _dio;

  /// Выполняет GET запрос с retry
  Future<T> get<T>({
    required String path,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? parser,
    int maxRetries = 3,  // Увеличено для fallback
    bool checkNetwork = true,
  }) async {
    return _executeWithRetry(
      () => _dio.get(
        path,
        queryParameters: queryParameters,
      ),
      parser: parser,
      maxRetries: maxRetries,
      checkNetwork: checkNetwork,
      method: 'GET',
      path: path,
    );
  }

  /// Выполняет POST запрос с retry
  Future<T> post<T>({
    required String path,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? parser,
    int maxRetries = 3,  // Увеличено для fallback
    bool checkNetwork = true,
    bool removeAuth = false,
  }) async {
    return _executeWithRetry(
      () {
        final options = removeAuth
          ? Options(headers: {'Authorization': null})
          : null;
        
        return _dio.post(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
        );
      },
      parser: parser,
      maxRetries: maxRetries,
      checkNetwork: checkNetwork,
      method: 'POST',
      path: path,
    );
  }

  /// Выполняет PUT запрос с retry
  Future<T> put<T>({
    required String path,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? parser,
    int maxRetries = 3,  // Увеличено для fallback
    bool checkNetwork = true,
  }) async {
    return _executeWithRetry(
      () => _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
      ),
      parser: parser,
      maxRetries: maxRetries,
      checkNetwork: checkNetwork,
      method: 'PUT',
      path: path,
    );
  }

  /// Выполняет DELETE запрос с retry
  Future<T> delete<T>({
    required String path,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? parser,
    int maxRetries = 3,  // Увеличено для fallback
    bool checkNetwork = true,
  }) async {
    return _executeWithRetry(
      () => _dio.delete(
        path,
        queryParameters: queryParameters,
      ),
      parser: parser,
      maxRetries: maxRetries,
      checkNetwork: checkNetwork,
      method: 'DELETE',
      path: path,
    );
  }

  /// Внутренний метод для выполнения запроса с retry
  Future<T> _executeWithRetry<T>(
    Future<Response> Function() request, {
    T Function(dynamic)? parser,
    int maxRetries = 1,
    bool checkNetwork = true,
    required String method,
    required String path,
  }) async {
    // Reset to main server for each request
    ConfigFallback.resetToMain();
    _dio.options.baseUrl = ApiConfig.baseUrl;

    int attempt = 0;
    int serverAttempt = 0;

    while (attempt <= maxRetries) {
      // Switch to next server for retries
      if (serverAttempt > 0) {
        final currentServer = ConfigFallback.serverName;
        ConfigFallback.switchToNextServer();
        final newServer = ConfigFallback.serverName;
        if (currentServer != newServer) {
          _dio.options.baseUrl = ApiConfig.baseUrl;
          AppLogger.w('🔄 [FALLBACK] Switched to $newServer server for retry attempt ${serverAttempt + 1}', _logTag);
        }
      }
      serverAttempt++;

      try {
        // Проверяем интернет перед запросом
        if (checkNetwork) {
          final hasConnection = await _networkChecker.hasInternetConnection();
          if (!hasConnection) {
            AppLogger.w('❌ No internet connection for $method $path', _logTag);
            throw ApiError(
              message: 'No internet connection',
              code: 'NETWORK_ERROR',
            );
          }
        }

        final response = await request();
        
        // Парсим ответ
        if (parser != null) {
          return parser(response.data);
        }
        
        return response.data as T;
      } on ApiError {
        rethrow;
      } catch (e) {
        attempt++;
        
        if (attempt > maxRetries) {
          AppLogger.e(
            '❌ Request failed after $maxRetries retries: $method $path',
            _logTag,
            e,
          );
          throw ApiError.fromDioException(e);
        }
        
        AppLogger.w(
          '⚠️ Retry $attempt/$maxRetries for $method $path',
          _logTag,
        );
        
        // Ждем перед retry
        await Future.delayed(
          Duration(seconds: attempt),
        );
      }
    }
    
    throw ApiError(
      message: 'Request failed',
      code: 'UNKNOWN_ERROR',
    );
  }

  /// Получает Dio инстанс для прямого использования
  Dio get dio => _dio;

}
