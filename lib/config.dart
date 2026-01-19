/// Конфигурация приложения
library;

class AppConfig {
  // Единый домен для всех сервисов
  static const String domain = 'httpapi.pixeltoo.ru';
  
  // HTTP API базовый URL
  static const String httpBase = 'https://$domain';
  
  // Socket.IO URL (тот же домен, используется для реального времени)
  static const String socketIOUrl = 'https://$domain';
  
  // Таймауты
  static const Duration connectTimeout = Duration(seconds: 60);
  static const Duration receiveTimeout = Duration(seconds: 90);
  static const Duration sendTimeout = Duration(seconds: 60);
}