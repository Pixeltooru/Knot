import 'package:freezed_annotation/freezed_annotation.dart';

part 'log_entry.freezed.dart';
part 'log_entry.g.dart';

enum LogLevel {
  debug,
  info,
  warning,
  error,
  critical,
}

@freezed
class LogEntry with _$LogEntry {
  const LogEntry._();

  const factory LogEntry({
    required String message,
    required LogLevel level,
    required DateTime timestamp,
    String? tag,
    String? stackTrace,
    Map<String, dynamic>? metadata,
  }) = _LogEntry;

  factory LogEntry.fromJson(Map<String, dynamic> json) =>
      _$LogEntryFromJson(json);

  String get formattedTime {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}';
  }

  String get formattedDate {
    return '${timestamp.year}-${timestamp.month.toString().padLeft(2, '0')}-${timestamp.day.toString().padLeft(2, '0')}';
  }

  String get levelEmoji {
    switch (level) {
      case LogLevel.debug:
        return '🔷';
      case LogLevel.info:
        return '🔵';
      case LogLevel.warning:
        return '🟡';
      case LogLevel.error:
        return '🔴';
      case LogLevel.critical:
        return '🚨';
    }
  }

  String get levelName {
    return level.toString().split('.').last.toUpperCase();
  }
}
