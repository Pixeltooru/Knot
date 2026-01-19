import 'logger.dart';

/// Утилита для безопасного парсинга ID пользователей
/// Решает проблемы с некорректными данными типа 'test' вместо числовых ID
class IdParser {
  /// Безопасно парсит строку в int, возвращает null если невозможно
  static int? tryParseInt(dynamic value) {
    if (value == null) return null;
    
    if (value is int) return value;
    
    if (value is String) {
      // Проверяем что строка содержит только цифры
      if (RegExp(r'^\d+$').hasMatch(value)) {
        return int.tryParse(value);
      }
      return null;
    }
    
    return null;
  }
  
  /// Безопасно парсит строку в int, возвращает defaultValue если невозможно
  static int parseIntWithDefault(dynamic value, int defaultValue) {
    return tryParseInt(value) ?? defaultValue;
  }
  
  /// Проверяет является ли значение валидным ID пользователя
  static bool isValidUserId(dynamic value) {
    if (value == null) return false;
    
    if (value is int) return value > 0;
    
    if (value is String) {
      if (value.isEmpty) return false;
      // Проверяем что строка содержит только цифры и не пустая
      if (RegExp(r'^\d+$').hasMatch(value)) {
        final parsed = int.tryParse(value);
        return parsed != null && parsed > 0;
      }
      // Для строковых ID (например, unique_id) проверяем что не пустая и не 'test'
      return value.isNotEmpty && value != 'test' && value != 'null' && value != 'undefined';
    }
    
    return false;
  }
  
  /// Нормализует user_id в строку для API запросов
  static String? normalizeUserId(dynamic value) {
    if (value == null) return null;
    
    if (value is int) return value.toString();
    
    if (value is String) {
      if (value.isEmpty || value == 'test' || value == 'null' || value == 'undefined') {
        return null;
      }
      return value;
    }
    
    return null;
  }
  
  /// Извлекает user_id из различных форматов данных
  static String? extractUserId(Map<String, dynamic> data) {
    // Пробуем разные возможные ключи
    final candidates = [
      data['user_id'],
      data['unique_id'], 
      data['from_id'],
      data['requester_id'],
      data['target_id'],
      data['id'],
    ];
    
    for (final candidate in candidates) {
      final normalized = normalizeUserId(candidate);
      if (normalized != null && isValidUserId(normalized)) {
        return normalized;
      }
    }
    
    return null;
  }
  
  /// Логирует предупреждение о некорректном ID
  static void logInvalidId(String context, dynamic value) {
    AppLogger.w('Invalid user ID detected: $value (type: ${value.runtimeType})', context);
  }
}