/// Типы исключений приложения
enum AppExceptionType {
  network,
  authentication,
  validation,
  server,
  unknown,
}

/// Базовое исключение приложения
class AppException implements Exception {
  final String message;
  final AppExceptionType type;
  final dynamic originalError;

  const AppException({
    required this.message,
    this.type = AppExceptionType.unknown,
    this.originalError,
  });

  @override
  String toString() => 'AppException: $message';
}