/// Базовый класс исключений приложения
abstract class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;
  final StackTrace? stackTrace;
  
  AppException({
    required this.message,
    this.code,
    this.originalError,
    this.stackTrace,
  });
  
  @override
  String toString() => message;
}

/// Ошибки сети
class NetworkException extends AppException {
  NetworkException({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

/// Ошибки API
class ApiException extends AppException {
  final int? statusCode;
  final String? endpoint;
  
  ApiException({
    required super.message,
    super.code,
    this.statusCode,
    this.endpoint,
    super.originalError,
    super.stackTrace,
  });
}

/// Ошибки авторизации
class AuthException extends AppException {
  AuthException({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

/// Ошибки валидации
class ValidationException extends AppException {
  final Map<String, String>? fields;
  
  ValidationException({
    required super.message,
    super.code,
    this.fields,
    super.originalError,
    super.stackTrace,
  });
}

/// Ошибки хранилища
class StorageException extends AppException {
  StorageException({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

/// Ошибки шифрования
class EncryptionException extends AppException {
  EncryptionException({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

/// Ошибки WebSocket
class WebSocketException extends AppException {
  WebSocketException({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

/// Ошибки WebRTC
class WebRTCException extends AppException {
  WebRTCException({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

/// Не найдено
class NotFoundException extends AppException {
  NotFoundException({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

/// Таймаут
class TimeoutException extends AppException {
  TimeoutException({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

/// Неизвестная ошибка
class UnknownException extends AppException {
  UnknownException({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}
