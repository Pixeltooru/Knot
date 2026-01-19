import 'package:logger/logger.dart';

/// Централизованный логгер приложения
class AppLogger {
  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  static void d(String message, [String? tag]) {
    _logger.d('${tag != null ? '[$tag] ' : ''}$message');
  }

  static void i(String message, [String? tag]) {
    _logger.i('${tag != null ? '[$tag] ' : ''}$message');
  }

  static void w(String message, [String? tag]) {
    _logger.w('${tag != null ? '[$tag] ' : ''}$message');
  }

  static void e(String message, [String? tag]) {
    _logger.e('${tag != null ? '[$tag] ' : ''}$message');
  }

  static void wtf(String message, [String? tag]) {
    _logger.f('${tag != null ? '[$tag] ' : ''}$message');
  }
}