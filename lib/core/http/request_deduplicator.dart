import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import '../utils/logger.dart';

/// Дедупликатор HTTP запросов для предотвращения дублирования
class RequestDeduplicator {
  static final RequestDeduplicator _instance = RequestDeduplicator._internal();
  factory RequestDeduplicator() => _instance;
  RequestDeduplicator._internal();

  final Map<String, Future<Response>> _pendingRequests = {};
  final Map<String, DateTime> _requestTimes = {};
  
  static const Duration cleanupInterval = Duration(minutes: 5);
  Timer? _cleanupTimer;

  /// Инициализация дедупликатора
  void initialize() {
    _startCleanupTimer();
    AppLogger.i('🔄 [DEDUP] Request deduplicator initialized', 'RequestDedup');
  }

  /// Выполнение дедуплицированного запроса
  Future<Response> dedupedRequest(
    String key,
    Future<Response> Function() request, {
    Duration? timeout,
  }) async {
    // Проверяем, есть ли уже такой запрос в процессе
    final existingRequest = _pendingRequests[key];
    if (existingRequest != null) {
      AppLogger.d('🔄 [DEDUP] Reusing existing request: $key', 'RequestDedup');
      try {
        return await existingRequest;
      } catch (e) {
        // Если существующий запрос упал, удаляем его и создаем новый
        _pendingRequests.remove(key);
        _requestTimes.remove(key);
        AppLogger.w('🔄 [DEDUP] Existing request failed, retrying: $key', 'RequestDedup', e);
      }
    }

    AppLogger.d('🔄 [DEDUP] Creating new request: $key', 'RequestDedup');
    
    // Создаем новый запрос
    final requestFuture = _executeRequest(request, timeout);
    _pendingRequests[key] = requestFuture;
    _requestTimes[key] = DateTime.now();

    try {
      final response = await requestFuture;
      AppLogger.d('🔄 [DEDUP] Request completed successfully: $key', 'RequestDedup');
      return response;
    } catch (e) {
      AppLogger.w('🔄 [DEDUP] Request failed: $key', 'RequestDedup', e);
      rethrow;
    } finally {
      // Удаляем запрос из кэша после завершения
      _pendingRequests.remove(key);
      _requestTimes.remove(key);
    }
  }

  /// Выполнение запроса с таймаутом
  Future<Response> _executeRequest(
    Future<Response> Function() request,
    Duration? timeout,
  ) async {
    if (timeout != null) {
      return await request().timeout(timeout);
    } else {
      return await request();
    }
  }

  /// Генерация ключа для GET запроса
  static String generateGetKey(String path, Map<String, dynamic>? queryParams) {
    final sortedParams = queryParams?.entries.toList()
      ?..sort((a, b) => a.key.compareTo(b.key));
    
    final paramString = sortedParams?.map((e) => '${e.key}=${e.value}').join('&') ?? '';
    return 'GET:$path${paramString.isNotEmpty ? '?$paramString' : ''}';
  }

  /// Генерация ключа для POST запроса (только для идемпотентных операций)
  static String generatePostKey(String path, dynamic data) {
    String dataHash = '';
    if (data != null) {
      try {
        final jsonString = jsonEncode(data);
        dataHash = jsonString.hashCode.toString();
      } catch (e) {
        dataHash = data.toString().hashCode.toString();
      }
    }
    return 'POST:$path:$dataHash';
  }

  /// Генерация ключа для запроса пользовательских данных
  static String generateUserDataKey(String endpoint, String userId) {
    return 'USER_DATA:$endpoint:$userId';
  }

  /// Генерация ключа для запроса публичных ключей
  static String generatePublicKeyKey(String userId) {
    return 'PUBLIC_KEY:$userId';
  }

  /// Генерация ключа для запроса статуса пользователя
  static String generateUserStatusKey(String userId) {
    return 'USER_STATUS:$userId';
  }

  /// Генерация ключа для запроса профиля пользователя
  static String generateUserProfileKey(String userId) {
    return 'USER_PROFILE:$userId';
  }

  /// Отмена всех ожидающих запросов
  void cancelAllRequests() {
    AppLogger.i('🔄 [DEDUP] Cancelling ${_pendingRequests.length} pending requests', 'RequestDedup');
    
    // Dio запросы нельзя отменить напрямую, но мы можем очистить кэш
    _pendingRequests.clear();
    _requestTimes.clear();
  }

  /// Отмена запросов по паттерну
  void cancelRequestsByPattern(String pattern) {
    final keysToRemove = _pendingRequests.keys
        .where((key) => key.contains(pattern))
        .toList();
    
    AppLogger.i('🔄 [DEDUP] Cancelling ${keysToRemove.length} requests matching pattern: $pattern', 'RequestDedup');
    
    for (final key in keysToRemove) {
      _pendingRequests.remove(key);
      _requestTimes.remove(key);
    }
  }

  /// Запуск таймера очистки устаревших запросов
  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(cleanupInterval, (_) {
      _cleanupExpiredRequests();
    });
  }

  /// Очистка устаревших запросов
  void _cleanupExpiredRequests() {
    final now = DateTime.now();
    final expiredKeys = <String>[];
    
    for (final entry in _requestTimes.entries) {
      if (now.difference(entry.value) > Duration(minutes: 10)) {
        expiredKeys.add(entry.key);
      }
    }
    
    if (expiredKeys.isNotEmpty) {
      AppLogger.d('🔄 [DEDUP] Cleaning up ${expiredKeys.length} expired requests', 'RequestDedup');
      
      for (final key in expiredKeys) {
        _pendingRequests.remove(key);
        _requestTimes.remove(key);
      }
    }
  }

  /// Получение статистики дедупликатора
  Map<String, dynamic> getStatistics() {
    return {
      'pending_requests': _pendingRequests.length,
      'request_keys': _pendingRequests.keys.toList(),
      'oldest_request': _requestTimes.values.isNotEmpty
          ? _requestTimes.values.reduce((a, b) => a.isBefore(b) ? a : b).toIso8601String()
          : null,
      'newest_request': _requestTimes.values.isNotEmpty
          ? _requestTimes.values.reduce((a, b) => a.isAfter(b) ? a : b).toIso8601String()
          : null,
    };
  }

  /// Остановка дедупликатора
  void dispose() {
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    cancelAllRequests();
    AppLogger.i('🔄 [DEDUP] Request deduplicator disposed', 'RequestDedup');
  }
}

/// Расширение для Dio с поддержкой дедупликации
extension DioDeduplication on Dio {
  /// GET запрос с дедупликацией
  Future<Response<T>> getDeduplicated<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    Duration? timeout,
  }) async {
    final key = RequestDeduplicator.generateGetKey(path, queryParameters);
    
    return await RequestDeduplicator().dedupedRequest(
      key,
      () => get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      ),
      timeout: timeout,
    ) as Response<T>;
  }

  /// POST запрос с дедупликацией (только для идемпотентных операций)
  Future<Response<T>> postDeduplicated<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    Duration? timeout,
  }) async {
    final key = RequestDeduplicator.generatePostKey(path, data);
    
    return await RequestDeduplicator().dedupedRequest(
      key,
      () => post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      ),
      timeout: timeout,
    ) as Response<T>;
  }
}