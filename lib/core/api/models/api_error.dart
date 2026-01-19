/// Единая модель ошибки API
class ApiError implements Exception {
  final String message;
  final String? code;
  final int? statusCode;
  final dynamic originalError;
  final StackTrace? stackTrace;

  ApiError({
    required this.message,
    this.code,
    this.statusCode,
    this.originalError,
    this.stackTrace,
  });

  factory ApiError.fromDioException(dynamic error) {
    if (error is Exception) {
      final message = error.toString();
      
      // DioException
      if (message.contains('DioException')) {
        if (message.contains('SocketException')) {
          return ApiError(
            message: 'Network error: No internet connection',
            code: 'NETWORK_ERROR',
            originalError: error,
          );
        }
        if (message.contains('TimeoutException')) {
          return ApiError(
            message: 'Request timeout',
            code: 'TIMEOUT_ERROR',
            originalError: error,
          );
        }
      }
      
      return ApiError(
        message: message,
        code: 'UNKNOWN_ERROR',
        originalError: error,
      );
    }
    
    return ApiError(
      message: 'Unknown error occurred',
      code: 'UNKNOWN_ERROR',
      originalError: error,
    );
  }

  factory ApiError.fromResponse(int statusCode, dynamic responseData) {
    String message = 'Server error';
    String? code;

    if (responseData is Map<String, dynamic>) {
      message = responseData['message'] ?? responseData['error'] ?? message;
      code = responseData['code'];
    } else if (responseData is String) {
      message = responseData;
    }

    return ApiError(
      message: message,
      code: code,
      statusCode: statusCode,
    );
  }

  bool get isNetworkError => code == 'NETWORK_ERROR';
  bool get isTimeoutError => code == 'TIMEOUT_ERROR';
  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  @override
  String toString() => 'ApiError(message: $message, code: $code, statusCode: $statusCode)';
}
