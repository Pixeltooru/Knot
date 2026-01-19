import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'logger.dart';

/// Логирование в файл для диагностики
class FileLogger {
  static FileLogger? _instance;
  static FileLogger get instance => _instance ??= FileLogger._();
  FileLogger._();

  static const String _logFileName = 'log_mvp.txt';
  static File? _logFile;
  static final StreamController<String> _logStream = StreamController<String>.broadcast();
  static bool _isInitialized = false;

  /// Инициализация файлового логгера
  static Future<void> initialize() async {
    if (_isInitialized) return;

    // На веб-платформе файловое логирование не поддерживается
    if (kIsWeb) {
      AppLogger.i('File logger skipped on web platform', 'FileLogger');
      return;
    }

    try {
      // Запрашиваем разрешения на запись
      await _requestPermissions();

      // Получаем путь к папке Downloads
      final downloadsPath = await _getDownloadsPath();
      _logFile = File('$downloadsPath/$_logFileName');

      // Создаем файл если его нет
      if (!await _logFile!.exists()) {
        await _logFile!.create(recursive: true);
      }

      // Записываем заголовок
      await _writeToFile('=== MVP APP LOG STARTED ===');
      await _writeToFile('Timestamp: ${DateTime.now().toIso8601String()}');
      await _writeToFile('Device: ${kIsWeb ? 'web' : Platform.operatingSystem}');
      await _writeToFile('=====================================');

      _isInitialized = true;
      AppLogger.i('File logger initialized: ${_logFile!.path}', 'FileLogger');
    } catch (e) {
      AppLogger.e('Failed to initialize file logger', 'FileLogger', e);
    }
  }

  /// Запрос разрешений
  static Future<void> _requestPermissions() async {
    try {
      if (Platform.isAndroid) {
        final status = await Permission.storage.request();
        if (!status.isGranted) {
          AppLogger.w('Storage permission not granted', 'FileLogger');
        }
      }
    } catch (e) {
      AppLogger.w('Failed to request permissions', 'FileLogger', e);
    }
  }

  /// Получение пути к папке Downloads
  static Future<String> _getDownloadsPath() async {
    try {
      if (Platform.isAndroid) {
        // Для Android используем внешнее хранилище
        final directory = Directory('/storage/emulated/0/Download');
        if (await directory.exists()) {
          return directory.path;
        }
        
        // Fallback к getExternalStorageDirectory
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          final downloadsDir = Directory('${externalDir.path}/Download');
          if (!await downloadsDir.exists()) {
            await downloadsDir.create(recursive: true);
          }
          return downloadsDir.path;
        }
      }
      
      // Fallback к documents directory
      final documentsDir = await getApplicationDocumentsDirectory();
      return documentsDir.path;
    } catch (e) {
      AppLogger.e('Failed to get downloads path', 'FileLogger', e);
      final documentsDir = await getApplicationDocumentsDirectory();
      return documentsDir.path;
    }
  }

  /// Запись в файл
  static Future<void> _writeToFile(String message) async {
    if (_logFile == null) return;

    try {
      final timestamp = DateTime.now().toIso8601String();
      final logEntry = '[$timestamp] $message\n';
      await _logFile!.writeAsString(logEntry, mode: FileMode.append);
    } catch (e) {
      // Игнорируем ошибки записи в файл чтобы не создавать циклы
    }
  }

  /// Логирование сообщения
  static Future<void> log(String level, String message, String tag, [Object? error]) async {
    if (!_isInitialized) return;

    try {
      final logMessage = '[$level] [$tag] $message${error != null ? ' | Error: $error' : ''}';
      await _writeToFile(logMessage);
      
      // Добавляем в стрим для real-time мониторинга
      _logStream.add(logMessage);
    } catch (e) {
      // Игнорируем ошибки логирования
    }
  }

  /// Логирование информации
  static Future<void> info(String message, String tag) async {
    await log('INFO', message, tag);
  }

  /// Логирование предупреждений
  static Future<void> warning(String message, String tag, [Object? error]) async {
    await log('WARN', message, tag, error);
  }

  /// Логирование ошибок
  static Future<void> error(String message, String tag, [Object? error]) async {
    await log('ERROR', message, tag, error);
  }

  /// Логирование отладочной информации
  static Future<void> debug(String message, String tag) async {
    await log('DEBUG', message, tag);
  }

  /// Логирование использования памяти
  static Future<void> memory(String message, int memoryMB) async {
    await log('MEMORY', '$message (${memoryMB}MB)', 'Memory');
  }

  /// Логирование UI событий
  static Future<void> ui(String message, String screen) async {
    await log('UI', message, screen);
  }

  /// Логирование жизненного цикла
  static Future<void> lifecycle(String message, String component) async {
    await log('LIFECYCLE', message, component);
  }

  /// Получение пути к файлу лога
  static String? getLogFilePath() {
    return _logFile?.path;
  }

  /// Очистка старых логов (оставляем только последние 1000 строк)
  static Future<void> cleanOldLogs() async {
    if (_logFile == null || !await _logFile!.exists()) return;

    try {
      final lines = await _logFile!.readAsLines();
      if (lines.length > 1000) {
        final recentLines = lines.skip(lines.length - 1000).toList();
        await _logFile!.writeAsString(recentLines.join('\n'));
        await _writeToFile('=== LOG CLEANED - KEPT LAST 1000 ENTRIES ===');
      }
    } catch (e) {
      AppLogger.w('Failed to clean old logs', 'FileLogger', e);
    }
  }

  /// Получение стрима логов для real-time мониторинга
  static Stream<String> get logStream => _logStream.stream;

  /// Закрытие файлового логгера
  static Future<void> dispose() async {
    try {
      await _writeToFile('=== MVP APP LOG ENDED ===');
      await _logStream.close();
      _isInitialized = false;
    } catch (e) {
      // Игнорируем ошибки при закрытии
    }
  }
}
