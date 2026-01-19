import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/logger.dart';
import 'isolate_error_handler.dart';
// import '../utils/memory_manager.dart'; // ОТКЛЮЧЕН

/// Глобальный обработчик ошибок и крашей
class GlobalErrorHandler {
  static GlobalErrorHandler? _instance;
  static GlobalErrorHandler get instance =>
      _instance ??= GlobalErrorHandler._();
  GlobalErrorHandler._();

  static const String _logTag = 'GlobalErrorHandler';
  static bool _isInitialized = false;

  // Счетчики ошибок для предотвращения спама
  static final Map<String, int> _errorCounts = {};
  static final Map<String, DateTime> _lastErrorTimes = {};
  static const int _maxErrorsPerMinute = 5;
  
  // Обработчик ошибок изолятов
  static StreamSubscription<IsolateError>? _isolateErrorSubscription;

  /// Инициализация глобального обработчика ошибок
  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      AppLogger.i('Initializing Global Error Handler...', _logTag);

      // 1. Обработчик Flutter ошибок
      FlutterError.onError = (FlutterErrorDetails details) {
        _handleFlutterError(details);
      };

      // 2. Обработчик ошибок в других изолятах
      Isolate.current.addErrorListener(
        RawReceivePort((pair) async {
          final List<dynamic> errorAndStacktrace = pair;
          final error = errorAndStacktrace.first;
          final stackTrace = errorAndStacktrace.last;
          await _handleIsolateError(error, stackTrace);
        }).sendPort,
      );

      // 3. Обработчик необработанных асинхронных ошибок
      PlatformDispatcher.instance.onError = (error, stack) {
        _handlePlatformError(error, stack);
        return true;
      };

      // 4. Инициализация менеджера памяти - ОТКЛЮЧЕНО
      // await MemoryManager.initialize(); // вызывает зависания
      
      // 5. Подписываемся на ошибки изолятов
      _isolateErrorSubscription = IsolateErrorHandler.instance.errorStream.listen(
        (isolateError) {
          AppLogger.e(
            'Isolate ${isolateError.isolateName} error: ${isolateError.type}',
            _logTag,
            isolateError.error,
            isolateError.stackTrace,
          );
          _writeToSystemLog(
            'ISOLATE_${isolateError.type.name.toUpperCase()}',
            '${isolateError.isolateName}: ${isolateError.error}',
            isolateError.stackTrace,
          );
        },
      );

      _isInitialized = true;
      AppLogger.i('Global Error Handler initialized successfully', _logTag);
    } catch (e, stackTrace) {
      AppLogger.e(
        'Failed to initialize Global Error Handler',
        _logTag,
        e,
        stackTrace,
      );
    }
  }

  /// Обработка Flutter ошибок
  static void _handleFlutterError(FlutterErrorDetails details) {
    final errorKey = '${details.exception.runtimeType}:${details.library}';

    if (_shouldSkipError(errorKey)) return;

    AppLogger.e(
      'Flutter Error: ${details.exception}',
      _logTag,
      details.exception,
      details.stack,
    );

    // Запись в системный лог
    _writeToSystemLog(
      'FLUTTER_ERROR',
      details.exception.toString(),
      details.stack,
    );

    // Проверка памяти при ошибке - ОТКЛЮЧЕНО
    // MemoryManager.checkMemoryUsage();

    // В debug режиме показываем детали
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  }

  /// Обработка ошибок в изолятах
  static Future<void> _handleIsolateError(
    dynamic error,
    dynamic stackTrace,
  ) async {
    final errorKey = error.runtimeType.toString();

    if (_shouldSkipError(errorKey)) return;

    AppLogger.e('Isolate Error: $error', _logTag, error, stackTrace);
    _writeToSystemLog('ISOLATE_ERROR', error.toString(), stackTrace);

    // Принудительная очистка памяти при критической ошибке - ОТКЛЮЧЕНО
    // await MemoryManager.forceCleanup();
  }

  /// Обработка платформенных ошибок
  static bool _handlePlatformError(Object error, StackTrace stack) {
    final errorKey = error.runtimeType.toString();

    if (_shouldSkipError(errorKey)) return true;

    AppLogger.e('Platform Error: $error', _logTag, error, StackTrace.current);
    _writeToSystemLog('PLATFORM_ERROR', error.toString(), stack);

    // Проверка критичности ошибки
    if (_isCriticalError(error)) {
      // MemoryManager.emergencyCleanup(); // ОТКЛЮЧЕНО
    }

    return true;
  }

  /// Проверка, нужно ли пропустить ошибку (антиспам)
  static bool _shouldSkipError(String errorKey) {
    final now = DateTime.now();
    final lastTime = _lastErrorTimes[errorKey];
    final count = _errorCounts[errorKey] ?? 0;

    // Сброс счетчика если прошла минута
    if (lastTime == null || now.difference(lastTime).inMinutes >= 1) {
      _errorCounts[errorKey] = 1;
      _lastErrorTimes[errorKey] = now;
      return false;
    }

    // Проверка лимита ошибок в минуту
    if (count >= _maxErrorsPerMinute) {
      return true; // Пропускаем
    }

    _errorCounts[errorKey] = count + 1;
    return false;
  }

  /// Проверка критичности ошибки
  static bool _isCriticalError(Object error) {
    final errorString = error.toString().toLowerCase();
    return errorString.contains('outofmemory') ||
        errorString.contains('stackoverflow') ||
        errorString.contains('native') ||
        errorString.contains('jni') ||
        errorString.contains('segmentation fault');
  }

  /// Запись в системный лог
  static void _writeToSystemLog(String type, String error, dynamic stack) {
    try {
      // Логирование в developer log (видно в adb logcat)
      developer.log(
        '[$type] $error',
        name: 'MVP_CLIENT_ERROR',
        error: error,
        stackTrace: stack is StackTrace ? stack : null,
        level: 1000, // ERROR level
      );

      // Дополнительно в системный лог Android
      if (Platform.isAndroid) {
        _writeToAndroidLog(type, error);
      }
    } catch (e) {
      // Игнорируем ошибки логирования
    }
  }

  /// Запись в Android системный лог
  static void _writeToAndroidLog(String type, String error) {
    try {
      // Используем platform channel для записи в Android Log
      const platform = MethodChannel('ru.pixeltoo.mlo/native');
      platform.invokeMethod('logError', {
        'type': type,
        'message': error,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      // Игнорируем ошибки platform channel
    }
  }

  /// Показать пользователю диалог с ошибкой
  static void showErrorDialog(
    BuildContext context,
    String title,
    String message,
  ) {
    if (!context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text(title),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message),
                const SizedBox(height: 16),
                Text(
                  'Логи отправлены для анализа',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
              if (kDebugMode)
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    // MemoryManager.forceCleanup(); // ОТКЛЮЧЕНО
                  },
                  child: const Text('Очистить память'),
                ),
            ],
          ),
    );
  }

  /// Обработка ошибок сети
  static void handleNetworkError(Object error, StackTrace? stack) {
    AppLogger.e('Network Error: $error', 'Network', error, StackTrace.current);
    _writeToSystemLog('NETWORK_ERROR', error.toString(), stack);
  }

  /// Обработка ошибок WebRTC
  static void handleWebRTCError(Object error, StackTrace? stack) {
    AppLogger.e('WebRTC Error: $error', 'WebRTC', error, StackTrace.current);
    _writeToSystemLog('WEBRTC_ERROR', error.toString(), stack);

    // WebRTC ошибки часто связаны с памятью - ОТКЛЮЧЕНО
    // MemoryManager.checkMemoryUsage();
  }

  /// Обработка ошибок базы данных
  static void handleDatabaseError(Object error, StackTrace? stack) {
    AppLogger.e('Database Error: $error', 'Database', error, StackTrace.current);
    _writeToSystemLog('DATABASE_ERROR', error.toString(), stack);
  }

  /// Получить статистику ошибок
  static Map<String, dynamic> getErrorStats() {
    return {
      'errorCounts': Map.from(_errorCounts),
      'lastErrorTimes': _lastErrorTimes.map(
        (key, value) => MapEntry(key, value.toIso8601String()),
      ),
      // 'memoryStats': MemoryManager.getMemoryStats(), // ОТКЛЮЧЕНО
    };
  }

  /// Очистить статистику ошибок
  static void clearErrorStats() {
    _errorCounts.clear();
    _lastErrorTimes.clear();
    AppLogger.i('Error statistics cleared', _logTag);
  }
  
  /// Остановить обработчик
  static void dispose() {
    _isolateErrorSubscription?.cancel();
    IsolateErrorHandler.instance.dispose();
    AppLogger.i('Global Error Handler disposed', _logTag);
  }
}
