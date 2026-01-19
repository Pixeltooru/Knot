/// API конфигурация и константы
///
/// ✅ ИСПРАВЛЕНО: Увеличены таймауты для нестабильной сети
/// Проблема: Сервер не отвечает в течение 30 секунд
/// Решение: Увеличены таймауты до 60-90 секунд
library;

import '../../config_fallback.dart';

class ApiConfig {
  // Base URLs - теперь через ConfigFallback
  static String get baseUrl => ConfigFallback.httpBase;
  
  // Socket.IO URL (используется вместо WebSocket)
  static String get socketIOUrl => ConfigFallback.socketIOUrl;
  
  // Для обратной совместимости (deprecated)
  @Deprecated('Use socketIOUrl instead. WebSocket replaced with Socket.IO')
  static String get wsUrl => socketIOUrl;
  
  // ✅ ИСПРАВЛЕНО: Увеличены таймауты для нестабильной сети
  // Было: 30 секунд - недостаточно для медленных соединений
  // Стало: 60 секунд для connect, 90 секунд для receive/send
  static const Duration connectTimeout = Duration(seconds: 60);
  static const Duration receiveTimeout = Duration(seconds: 90);
  static const Duration sendTimeout = Duration(seconds: 60);
  
  // ✅ НОВОЕ: Специальные таймауты для критических операций
  static const Duration loginTimeout = Duration(seconds: 120);
  static const Duration publicKeyTimeout = Duration(seconds: 45);
  static const Duration timeSyncTimeout = Duration(seconds: 30);
  
  // Endpoints
  static const String loginEndpoint = '/login';
  static const String registerEndpoint = '/register';
  static const String refreshTokenEndpoint = '/token/refresh';
  static const String validateSessionEndpoint = '/sessions/validate';
  static const String profileEndpoint = '/profile';
  static const String publicKeyEndpoint = '/public_key';
  static const String timeSyncEndpoint = '/time/sync';
  
  // ✅ ИСПРАВЛЕНО: Увеличено количество retry для критических операций
  // Token refresh retry settings
  static const int maxTokenRefreshRetries = 5;  // Было 3
  static const Duration tokenRefreshRetryDelay = Duration(seconds: 3);  // Было 2
  
  // Session validation retry settings
  static const int maxSessionValidationRetries = 4;  // Было 2
  static const Duration sessionValidationRetryDelay = Duration(seconds: 2);  // Было 1
  
  // ✅ НОВОЕ: Public key retry settings
  static const int maxPublicKeyRetries = 5;
  static const Duration publicKeyRetryDelay = Duration(seconds: 2);
  
  // ✅ НОВОЕ: Login retry settings
  static const int maxLoginRetries = 3;
  static const Duration loginRetryDelay = Duration(seconds: 3);
}
