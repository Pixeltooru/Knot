import 'dart:convert';

/// Утилиты валидации для MHP2 протокола
class MHP2Validation {
  /// Валидация Device ID (16-символьная hex строка)
  static bool isValidDeviceId(String deviceId) {
    return RegExp(r'^[a-fA-F0-9]{16}$').hasMatch(deviceId);
  }
  
  /// Валидация номера телефона (E.164 формат)
  static bool isValidPhoneNumber(String phone) {
    return RegExp(r'^\+[1-9]\d{1,14}$').hasMatch(phone);
  }
  
  /// Валидация User ID (8-значное число)
  static bool isValidUserId(String userId) {
    return RegExp(r'^\d{8}$').hasMatch(userId);
  }
  
  /// Валидация размера сообщения (максимум 1MB)
  static bool isValidMessageSize(String content) {
    return utf8.encode(content).length <= 1024 * 1024;
  }
  
  /// Валидация JWT токена (базовая проверка структуры)
  static bool isValidJWTStructure(String token) {
    final parts = token.split('.');
    return parts.length == 3 && 
           parts.every((part) => part.isNotEmpty);
  }
  
  /// Валидация Chat ID (положительное число)
  static bool isValidChatId(int chatId) {
    return chatId > 0;
  }
  
  /// Валидация Unique ID для DM (не пустая строка)
  static bool isValidUniqueId(String uniqueId) {
    return uniqueId.isNotEmpty && uniqueId.length <= 255;
  }
  
  /// Валидация типа сообщения
  static bool isValidMessageType(String messageType) {
    const validTypes = [
      'text',
      'image',
      'video',
      'audio',
      'file',
      'system',
      'sticker',
      'location',
      'contact',
    ];
    return validTypes.contains(messageType);
  }
  
  /// Валидация приоритета сообщения
  static bool isValidPriority(int priority) {
    return priority >= 0 && priority <= 10;
  }
  
  /// Валидация статуса пользователя
  static bool isValidUserStatus(String status) {
    const validStatuses = ['online', 'offline', 'away', 'busy', 'invisible'];
    return validStatuses.contains(status);
  }
  
  /// Валидация FCM токена (базовая проверка)
  static bool isValidFCMToken(String token) {
    return token.isNotEmpty && token.length > 50;
  }
  
  /// Валидация User Agent
  static bool isValidUserAgent(String userAgent) {
    // Формат: MVP/версия (платформа; тип; дополнительно)
    return RegExp(r'^MVP/\d+\.\d+\.\d+ \([^)]+\)$').hasMatch(userAgent);
  }
  
  /// Валидация метаданных сообщения
  static bool isValidMetadata(Map<String, dynamic>? metadata) {
    if (metadata == null) return true;
    
    // Проверяем размер метаданных (не более 10KB)
    try {
      final jsonString = jsonEncode(metadata);
      return utf8.encode(jsonString).length <= 10 * 1024;
    } catch (e) {
      return false;
    }
  }
  
  /// Валидация вложений
  static bool isValidAttachments(List<Map<String, dynamic>>? attachments) {
    if (attachments == null) return true;
    
    // Максимум 10 вложений
    if (attachments.length > 10) return false;
    
    // Проверяем каждое вложение
    for (final attachment in attachments) {
      if (!_isValidAttachment(attachment)) return false;
    }
    
    return true;
  }
  
  /// Валидация одного вложения
  static bool _isValidAttachment(Map<String, dynamic> attachment) {
    // Обязательные поля
    if (!attachment.containsKey('type') || 
        !attachment.containsKey('size')) {
      return false;
    }
    
    final type = attachment['type'] as String?;
    final size = attachment['size'] as int?;
    
    if (type == null || size == null) return false;
    
    // Валидные типы вложений
    const validAttachmentTypes = [
      'image',
      'video',
      'audio',
      'document',
      'archive',
    ];
    
    if (!validAttachmentTypes.contains(type)) return false;
    
    // Максимальный размер вложения (100MB)
    if (size > 100 * 1024 * 1024) return false;
    
    return true;
  }
  
  /// Валидация timestamp
  static bool isValidTimestamp(int timestamp) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final oneHourAgo = now - (60 * 60 * 1000);
    final oneHourLater = now + (60 * 60 * 1000);
    
    // Timestamp должен быть в пределах ±1 час от текущего времени
    return timestamp >= oneHourAgo && timestamp <= oneHourLater;
  }
  
  /// Валидация emoji для реакций
  static bool isValidEmoji(String emoji) {
    // Базовая проверка на emoji (Unicode)
    return RegExp(r'[\u{1F600}-\u{1F64F}]|[\u{1F300}-\u{1F5FF}]|[\u{1F680}-\u{1F6FF}]|[\u{1F1E0}-\u{1F1FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]', 
                  unicode: true).hasMatch(emoji);
  }
  
  /// Валидация handshake протокола
  static bool isValidHandshakeProtocol(String protocol) {
    const validProtocols = ['MLS', 'Signal', 'OMEMO', 'OTR'];
    return validProtocols.contains(protocol);
  }
  
  /// Комплексная валидация сообщения перед отправкой
  static ValidationResult validateMessage({
    String? recipientUniqueId,
    int? chatId,
    required String content,
    String messageType = 'text',
    int priority = 0,
    Map<String, dynamic>? metadata,
    List<Map<String, dynamic>>? attachments,
  }) {
    final errors = <String>[];
    
    // Проверяем получателя
    if (recipientUniqueId == null && chatId == null) {
      errors.add('Не указан получатель (recipientUniqueId или chatId)');
    }
    
    if (recipientUniqueId != null && !isValidUniqueId(recipientUniqueId)) {
      errors.add('Некорректный recipientUniqueId');
    }
    
    if (chatId != null && !isValidChatId(chatId)) {
      errors.add('Некорректный chatId');
    }
    
    // Проверяем содержимое
    if (content.isEmpty) {
      errors.add('Пустое содержимое сообщения');
    }
    
    if (!isValidMessageSize(content)) {
      errors.add('Размер сообщения превышает 1MB');
    }
    
    // Проверяем тип сообщения
    if (!isValidMessageType(messageType)) {
      errors.add('Некорректный тип сообщения: $messageType');
    }
    
    // Проверяем приоритет
    if (!isValidPriority(priority)) {
      errors.add('Некорректный приоритет: $priority (должен быть 0-10)');
    }
    
    // Проверяем метаданные
    if (!isValidMetadata(metadata)) {
      errors.add('Некорректные метаданные или превышен размер (10KB)');
    }
    
    // Проверяем вложения
    if (!isValidAttachments(attachments)) {
      errors.add('Некорректные вложения');
    }
    
    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
    );
  }
  
  /// Валидация конфигурации подключения
  static ValidationResult validateSocketConfig({
    required String serverUrl,
    required String deviceId,
    required String userAgent,
    String? jwtToken,
  }) {
    final errors = <String>[];
    
    // Проверяем URL сервера
    try {
      final uri = Uri.parse(serverUrl);
      if (!uri.hasScheme || (!uri.scheme.startsWith('ws') && !uri.scheme.startsWith('http'))) {
        errors.add('Некорректный URL сервера');
      }
    } catch (e) {
      errors.add('Некорректный формат URL сервера');
    }
    
    // Проверяем Device ID
    if (!isValidDeviceId(deviceId)) {
      errors.add('Некорректный Device ID (должен быть 16-символьная hex строка)');
    }
    
    // Проверяем User Agent
    if (!isValidUserAgent(userAgent)) {
      errors.add('Некорректный User Agent');
    }
    
    // Проверяем JWT токен если предоставлен
    if (jwtToken != null && !isValidJWTStructure(jwtToken)) {
      errors.add('Некорректная структура JWT токена');
    }
    
    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
    );
  }
}

/// Результат валидации
class ValidationResult {
  final bool isValid;
  final List<String> errors;
  
  const ValidationResult({
    required this.isValid,
    required this.errors,
  });
  
  /// Первая ошибка или null
  String? get firstError => errors.isNotEmpty ? errors.first : null;
  
  /// Все ошибки как строка
  String get errorsAsString => errors.join('; ');
  
  @override
  String toString() {
    return 'ValidationResult(isValid: $isValid, errors: $errors)';
  }
}