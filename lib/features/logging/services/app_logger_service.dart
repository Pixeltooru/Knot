// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../models/log_entry.dart';

class AppLoggerService {
  static final AppLoggerService _instance = AppLoggerService._internal();
  static const int _maxLogsPerDay = 1000;
  static const int _logRetentionDays = 7;

  final List<LogEntry> _memoryLogs = [];
  Timer? _cleanupTimer;
  bool _isInitialized = false;

  factory AppLoggerService() {
    return _instance;
  }

  AppLoggerService._internal();

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Запускаем периодическую очистку старых логов (каждый час)
      _cleanupTimer = Timer.periodic(
        const Duration(hours: 1),
        (_) => _cleanupOldLogs(),
      );

      _isInitialized = true;
      _addLog(
        'AppLoggerService initialized (in-memory only)',
        LogLevel.info,
        tag: 'LOGGER',
      );
    } catch (e) {
      print('❌ Failed to initialize AppLoggerService: $e');
    }
  }

  void dispose() {
    _cleanupTimer?.cancel();
  }

  void debug(String message, {String? tag, String? stackTrace}) {
    _addLog(message, LogLevel.debug, tag: tag, stackTrace: stackTrace);
  }

  void info(String message, {String? tag}) {
    _addLog(message, LogLevel.info, tag: tag);
  }

  void warning(String message, {String? tag, String? stackTrace}) {
    _addLog(message, LogLevel.warning, tag: tag, stackTrace: stackTrace);
  }

  void error(String message, {String? tag, String? stackTrace}) {
    _addLog(message, LogLevel.error, tag: tag, stackTrace: stackTrace);
  }

  void critical(String message, {String? tag, String? stackTrace}) {
    _addLog(message, LogLevel.critical, tag: tag, stackTrace: stackTrace);
  }

  void _addLog(
    String message,
    LogLevel level, {
    String? tag,
    String? stackTrace,
    Map<String, dynamic>? metadata,
  }) {
    final log = LogEntry(
      message: message,
      level: level,
      timestamp: DateTime.now(),
      tag: tag,
      stackTrace: stackTrace,
      metadata: metadata,
    );

    _memoryLogs.add(log);

    // Ограничиваем размер памяти
    if (_memoryLogs.length > _maxLogsPerDay * 2) {
      _memoryLogs.removeRange(0, _maxLogsPerDay);
    }

    // Выводим в консоль для отладки
    _printLog(log);
    
  }

  void _printLog(LogEntry log) {
    final prefix = '${log.levelEmoji} [${log.tag ?? 'APP'}] ${log.formattedTime}';
    print('$prefix ${log.message}');
    if (log.stackTrace != null) {
      print('Stack trace: ${log.stackTrace}');
    }
  }

  Future<void> _cleanupOldLogs() async {
    try {
      final now = DateTime.now();
      final cutoffDate = now.subtract(Duration(days: _logRetentionDays));

      final initialCount = _memoryLogs.length;
      _memoryLogs.removeWhere(
        (log) => log.timestamp.isBefore(cutoffDate),
      );

      if (initialCount != _memoryLogs.length) {
        final removed = initialCount - _memoryLogs.length;
        print('🧹 Cleaned up $removed old logs');
      }
    } catch (e) {
      print('❌ Failed to cleanup old logs: $e');
    }
  }

  List<LogEntry> getAllLogs() => List.unmodifiable(_memoryLogs);

  List<LogEntry> getLogsForDate(DateTime date) {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    return _memoryLogs
        .where((log) => DateFormat('yyyy-MM-dd').format(log.timestamp) == dateStr)
        .toList();
  }

  List<LogEntry> getLogsForLevel(LogLevel level) {
    return _memoryLogs.where((log) => log.level == level).toList();
  }

  List<LogEntry> getLogsForTag(String tag) {
    return _memoryLogs.where((log) => log.tag == tag).toList();
  }

  List<LogEntry> searchLogs(String query) {
    final lowerQuery = query.toLowerCase();
    return _memoryLogs
        .where((log) =>
            log.message.toLowerCase().contains(lowerQuery) ||
            (log.tag?.toLowerCase().contains(lowerQuery) ?? false))
        .toList();
  }

  Future<void> clearAllLogs() async {
    try {
      _memoryLogs.clear();
      print('✅ All logs cleared (in-memory only)');
    } catch (e) {
      print('❌ Failed to clear logs: $e');
    }
  }

  Future<String> exportLogsAsJson() async {
    try {
      final logsJson = _memoryLogs
          .map((log) => log.toJson())
          .toList();
      return jsonEncode(logsJson);
    } catch (e) {
      print('❌ Failed to export logs: $e');
      return '[]';
    }
  }

  Future<String> exportLogsAsText() async {
    try {
      final buffer = StringBuffer();
      buffer.writeln('=== MVP Application Logs ===');
      buffer.writeln('Generated: ${DateTime.now()}');
      buffer.writeln('Total logs: ${_memoryLogs.length}');
      buffer.writeln('');

      for (final log in _memoryLogs) {
        buffer.writeln(
          '${log.levelEmoji} [${log.tag ?? 'APP'}] ${log.formattedDate} ${log.formattedTime}',
        );
        buffer.writeln('  Message: ${log.message}');
        if (log.stackTrace != null) {
          buffer.writeln('  Stack trace: ${log.stackTrace}');
        }
        if (log.metadata != null) {
          buffer.writeln('  Metadata: ${jsonEncode(log.metadata)}');
        }
        buffer.writeln('');
      }

      return buffer.toString();
    } catch (e) {
      print('❌ Failed to export logs as text: $e');
      return '';
    }
  }

  int get totalLogs => _memoryLogs.length;

  int get debugLogs => _memoryLogs.where((l) => l.level == LogLevel.debug).length;
  int get infoLogs => _memoryLogs.where((l) => l.level == LogLevel.info).length;
  int get warningLogs => _memoryLogs.where((l) => l.level == LogLevel.warning).length;
  int get errorLogs => _memoryLogs.where((l) => l.level == LogLevel.error).length;
  int get criticalLogs => _memoryLogs.where((l) => l.level == LogLevel.critical).length;
}
