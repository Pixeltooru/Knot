import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/logging/services/app_logger_service.dart';
import '../../features/logging/models/log_entry.dart';

final appLoggerServiceProvider = Provider<AppLoggerService>((ref) {
  return AppLoggerService();
});

final appLoggerInitProvider = FutureProvider<void>((ref) async {
  final logger = ref.watch(appLoggerServiceProvider);
  await logger.initialize();
});

final allLogsProvider = StateNotifierProvider<LogsNotifier, List<LogEntry>>((ref) {
  final logger = ref.watch(appLoggerServiceProvider);
  return LogsNotifier(logger);
});

final logsStatsProvider = Provider<LogsStats>((ref) {
  final logger = ref.watch(appLoggerServiceProvider);
  return LogsStats(
    totalLogs: logger.totalLogs,
    debugLogs: logger.debugLogs,
    infoLogs: logger.infoLogs,
    warningLogs: logger.warningLogs,
    errorLogs: logger.errorLogs,
    criticalLogs: logger.criticalLogs,
  );
});

final logsForDateProvider = StateNotifierProvider.family<
    LogsNotifier,
    List<LogEntry>,
    DateTime>((ref, date) {
  final logger = ref.watch(appLoggerServiceProvider);
  return LogsNotifier(logger, initialLogs: logger.getLogsForDate(date));
});

final logsForLevelProvider = StateNotifierProvider.family<
    LogsNotifier,
    List<LogEntry>,
    LogLevel>((ref, level) {
  final logger = ref.watch(appLoggerServiceProvider);
  return LogsNotifier(logger, initialLogs: logger.getLogsForLevel(level));
});

final logsSearchProvider = StateNotifierProvider.family<
    LogsNotifier,
    List<LogEntry>,
    String>((ref, query) {
  final logger = ref.watch(appLoggerServiceProvider);
  return LogsNotifier(logger, initialLogs: logger.searchLogs(query));
});

class LogsNotifier extends StateNotifier<List<LogEntry>> {
  final AppLoggerService _logger;

  LogsNotifier(this._logger, {List<LogEntry>? initialLogs})
      : super(initialLogs ?? []) {
    _refreshLogs();
  }

  void _refreshLogs() {
    state = _logger.getAllLogs();
  }

  Future<void> clearAllLogs() async {
    await _logger.clearAllLogs();
    _refreshLogs();
  }

  Future<String> exportAsJson() async {
    return await _logger.exportLogsAsJson();
  }

  Future<String> exportAsText() async {
    return await _logger.exportLogsAsText();
  }
}

class LogsStats {
  final int totalLogs;
  final int debugLogs;
  final int infoLogs;
  final int warningLogs;
  final int errorLogs;
  final int criticalLogs;

  LogsStats({
    required this.totalLogs,
    required this.debugLogs,
    required this.infoLogs,
    required this.warningLogs,
    required this.errorLogs,
    required this.criticalLogs,
  });

  int get severeLogs => errorLogs + criticalLogs;
}
