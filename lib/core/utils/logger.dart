// ignore_for_file: avoid_print, unnecessary_string_interpolations

import 'dart:developer' as developer;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:knot/features/logging/services/app_logger_service.dart';

/// Логгер для приложения с расширенным логированием данных
/// ✅ ВСЕ логи записываются в AppLoggerService для сохранения в storage
class AppLogger {
  static const String _tag = 'knot_APP';
  static const String _logPrefix = '🔷 knot_CLIENT'; // Уникальный префикс для поиска в logcat
  
  /// Включить логи в release режиме (для отладки на телефоне)
  static const bool _enableReleaseLogging = false;
  
  /// Максимальная длина логируемых данных (чтобы не забивать логи)
  static const int _maxDataLength = 500;
  
  /// ✅ Глобальный экземпляр AppLoggerService для записи всех логов
  static AppLoggerService? _loggerService;
  
  /// ✅ Инициализация логгера с AppLoggerService
  static void initialize(AppLoggerService loggerService) {
    _loggerService = loggerService;
  }
  
  /// ✅ Вспомогательный метод для записи логов в AppLoggerService
  static void _writeToStorage(String message, String tag, String level, {String? stackTrace}) {
    if (_loggerService == null) return;
    
    try {
      switch (level) {
        case 'debug':
          _loggerService!.debug(message, tag: tag, stackTrace: stackTrace);
          break;
        case 'info':
          _loggerService!.info(message, tag: tag);
          break;
        case 'warning':
          _loggerService!.warning(message, tag: tag, stackTrace: stackTrace);
          break;
        case 'error':
          _loggerService!.error(message, tag: tag, stackTrace: stackTrace);
          break;
        case 'critical':
          _loggerService!.critical(message, tag: tag, stackTrace: stackTrace);
          break;
      }
    } catch (e) {
      // Если ошибка при записи - просто игнорируем
      print('⚠️ Failed to write log to storage: $e');
    }
  }
  
  /// Извлечение информации о вызывающем коде (файл, функция, строка)
  static Map<String, String> _getCallerInfo() {
    try {
      final stackTrace = StackTrace.current.toString();
      final lines = stackTrace.split('\n');
      
      // Ищем первую строку, которая не из logger.dart
      for (final line in lines) {
        if (line.contains('.dart') && !line.contains('logger.dart')) {
          // Извлекаем имя файла, функцию и номер строки
          // Формат: #0      Function (package:path/file.dart:123:45)
          final fileMatch = RegExp(r'([^/\\]+\.dart):(\d+)').firstMatch(line);
          final funcMatch = RegExp(r'(\w+)\s+\(').firstMatch(line);
          
          if (fileMatch != null) {
            final file = fileMatch.group(1) ?? 'unknown';
            final lineNum = fileMatch.group(2) ?? '?';
            final func = funcMatch?.group(1) ?? '?';
            
            return {
              'file': file,
              'line': lineNum,
              'func': func,
              'caller': '[$file:$lineNum] $func()',
            };
          }
        }
      }
    } catch (e) {
      // Если не удалось извлечь - просто игнорируем
    }
    return {
      'file': 'unknown',
      'line': '?',
      'func': '?',
      'caller': '[unknown:?] ?()',
    };
  }
  
  /// Форматирование данных для логирования
  static String _formatData(dynamic data) {
    if (data == null) return 'null';
    
    try {
      String formatted;
      if (data is Map || data is List) {
        formatted = jsonEncode(data);
      } else {
        formatted = data.toString();
      }
      
      // Обрезаем если слишком длинно
      if (formatted.length > _maxDataLength) {
        return '${formatted.substring(0, _maxDataLength)}... (truncated)';
      }
      return formatted;
    } catch (e) {
      return data.toString();
    }
  }
  
  /// Debug log
  static void d(String message, String tag, {dynamic data}) {
    // Only show debug logs in debug mode
    if (kDebugMode) {
      final caller = _getCallerInfo();
      final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
      final logMessage = '$_logPrefix [DEBUG] [$tag] ${caller['caller']} $message$dataStr';
      print(logMessage);
      developer.log(message, name: '$_tag.$tag', level: 500);
      // ✅ Записываем в AppLoggerService
      _writeToStorage(message, tag, 'debug');
    }
  }
  
  /// Info log
  static void i(String message, [String? tag, dynamic data]) {
    if (kDebugMode || _enableReleaseLogging) {
      final caller = _getCallerInfo();
      final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
      print('$_logPrefix ℹ️  [${tag ?? _tag}] ${caller['caller']} $message$dataStr');
      // ✅ Записываем в AppLoggerService
      _writeToStorage(message, tag ?? _tag, 'info');
    }
  }
  
  /// Warning log
  static void w(String message, [String? tag, Object? error, dynamic data]) {
    if (kDebugMode || _enableReleaseLogging) {
      final caller = _getCallerInfo();
      final errorStr = error != null ? '\n    ⚠️ Error: $error' : '';
      final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
      print('$_logPrefix ⚠️  [${tag ?? _tag}] ${caller['caller']} $message$errorStr$dataStr');
      // ✅ Записываем в AppLoggerService
      _writeToStorage(message, tag ?? _tag, 'warning');
    }
  }
  
  /// Error log
  static void e(String message, [String? tag, Object? error, StackTrace? stackTrace, dynamic data]) {
    final caller = _getCallerInfo();
    final errorStr = error != null ? '\n    ❌ Error: $error' : '';
    final stackStr = stackTrace != null ? '\n    Stack: $stackTrace' : '';
    final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
    print('$_logPrefix ❌ [${tag ?? _tag}] ${caller['caller']} $message$errorStr$dataStr$stackStr');
    // ✅ Записываем в AppLoggerService
    _writeToStorage(message, tag ?? _tag, 'error', stackTrace: stackTrace?.toString());
  }
  
  /// API request log (с логированием отправляемых данных)
  static void apiRequest(String method, String url, {Map<String, dynamic>? headers, dynamic body}) {
    final caller = _getCallerInfo();
    final headerStr = headers != null ? '\n    📋 Headers: ${_formatData(headers)}' : '';
    final bodyStr = body != null ? '\n    📦 Body: ${_formatData(body)}' : '';
    if (kDebugMode || _enableReleaseLogging) {
      print('$_logPrefix 🌐 [API_REQUEST] ${caller['caller']} [$method] → $url$headerStr$bodyStr');
      // ✅ Записываем в AppLoggerService
      _writeToStorage('[$method] $url', 'API_REQUEST', 'info');
    }
  }
  
  /// API response log (с логированием полученных данных)
  static void apiResponse(int statusCode, String url, {Map<String, dynamic>? headers, dynamic body}) {
    final caller = _getCallerInfo();
    final headerStr = headers != null ? '\n    📋 Headers: ${_formatData(headers)}' : '';
    final bodyStr = body != null ? '\n    📦 Body: ${_formatData(body)}' : '';
    if (kDebugMode || _enableReleaseLogging) {
      print('$_logPrefix 🌐 [API_RESPONSE] ${caller['caller']} ← [$statusCode] $url$headerStr$bodyStr');
      // ✅ Записываем в AppLoggerService
      _writeToStorage('[$statusCode] $url', 'API_RESPONSE', 'info');
    }
  }
  
  /// WebSocket send log (с логированием отправляемых данных)
  static void wsSend(String messageType, {dynamic data}) {
    if (kDebugMode || _enableReleaseLogging) {
      final caller = _getCallerInfo();
      final dataStr = data != null ? '\n    📤 ${_formatData(data)}' : '';
      print('$_logPrefix 🔌 [WS_SEND] ${caller['caller']} → $messageType$dataStr');
      // ✅ Записываем в AppLoggerService
      _writeToStorage(messageType, 'WS_SEND', 'info');
    }
  }
  
  /// WebSocket receive log (с логированием полученных данных)
  static void wsReceive(String messageType, {dynamic data}) {
    if (kDebugMode || _enableReleaseLogging) {
      final caller = _getCallerInfo();
      final dataStr = data != null ? '\n    📥 ${_formatData(data)}' : '';
      print('$_logPrefix 🔌 [WS_RECV] ${caller['caller']} ← $messageType$dataStr');
      // ✅ Записываем в AppLoggerService
      _writeToStorage(messageType, 'WS_RECV', 'info');
    }
  }

  /// WebRTC log
  static void webrtc(String message, {dynamic data}) {
    if (kDebugMode || _enableReleaseLogging) {
      final caller = _getCallerInfo();
      final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
      print('$_logPrefix 🗹 [WEBRTC] ${caller['caller']} $message$dataStr');
      // Записываем в AppLoggerService
      _writeToStorage(message, 'WEBRTC', 'info');
    }
  }
  
  /// Navigation log
  static void nav(String message, {dynamic data}) {
    if (kDebugMode || _enableReleaseLogging) {
      final caller = _getCallerInfo();
      final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
      print('$_logPrefix 🧷 [NAVIGATION] ${caller['caller']} $message$dataStr');
      // Записываем в AppLoggerService
      _writeToStorage(message, 'NAVIGATION', 'info');
    }
  }
  
  /// UI action log
  static void ui(String message, {dynamic data}) {
    if (kDebugMode || _enableReleaseLogging) {
      final caller = _getCallerInfo();
      final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
      print('$_logPrefix 🎨 [UI] ${caller['caller']} $message$dataStr');
      // Записываем в AppLoggerService
      _writeToStorage(message, 'UI', 'info');
    }
  }
  
  /// Lifecycle log
  static void lifecycle(String message, {dynamic data}) {
    if (kDebugMode || _enableReleaseLogging) {
      final caller = _getCallerInfo();
      final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
      print('$_logPrefix 🔄 [LIFECYCLE] ${caller['caller']} $message$dataStr');
      // ✅ Записываем в AppLoggerService
      _writeToStorage(message, 'LIFECYCLE', 'info');
    }
  }
  
  /// Auth log
  static void auth(String message, {dynamic data}) {
    if (kDebugMode || _enableReleaseLogging) {
      // ✅ Записываем в AppLoggerService
      _writeToStorage(message, 'AUTH', 'info');
    }
  }
  
  /// Device info log
  static void device(String message, {dynamic data}) {
    if (kDebugMode || _enableReleaseLogging) {
      final caller = _getCallerInfo();
      final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
      print('$_logPrefix 📱 [DEVICE] ${caller['caller']} $message$dataStr');
      // ✅ Записываем в AppLoggerService
      _writeToStorage(message, 'DEVICE', 'info');
    }
  }
  
  /// Performance log
  static void perf(String message, {int? durationMs, dynamic data}) {
    final caller = _getCallerInfo();
    final msg = durationMs != null ? '$message (${durationMs}ms)' : message;
    final dataStr = data != null ? '\n    📦 ${_formatData(data)}' : '';
    if (kDebugMode || _enableReleaseLogging) {
      print('$_logPrefix ⚡ [PERFORMANCE] ${caller['caller']} $msg$dataStr');
      // ✅ Записываем в AppLoggerService
      _writeToStorage(msg, 'PERFORMANCE', 'info');
    }
  }
}
