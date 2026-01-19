/// API константы для Knot приложения
/// Включает HTTP и Socket.IO конфигурацию
class APIConstants {
  // Базовые URL (будут настроены из конфигурации)
  static String httpBaseUrl = '';
  static String wsBaseUrl = '';
  static String socketIOUrl = '';
  
  // Настройка URL для разных окружений
  static void configureUrls({
    required String httpBase,
    required String wsBase,
  }) {
    httpBaseUrl = httpBase;
    wsBaseUrl = wsBase;
    
    // Socket.IO URL формируется из HTTP URL
    socketIOUrl = httpBase.replaceAll('/api', '/socket.io');
  }
  
  // WebSocket URL (устаревший - заменяется на Socket.IO)
  @Deprecated('Use socketIOServerUrl instead. WebSocket is being replaced with Socket.IO for better reliability.')
  static String get webSocketUrl => wsBaseUrl;
  
  // Socket.IO URL (новый)
  static String get socketIOServerUrl => socketIOUrl;
  
  // Таймауты
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);
  
  // Socket.IO таймауты
  static const Duration socketIOConnectTimeout = Duration(seconds: 10);
  static const Duration socketIOPingTimeout = Duration(seconds: 60);
  static const Duration socketIOPingInterval = Duration(seconds: 25);
  
  // Лимиты
  static const int maxRetries = 3;
  static const int maxFileSize = 50 * 1024 * 1024; // 50MB
  static const int maxMessageLength = 4096;
  
  // Заголовки
  static const Map<String, String> defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
  
  // User-Agent для разных платформ
  static String getUserAgent() {
    return 'MVP-Flutter-Client/1.0';
  }
  
  // Origin для Socket.IO безопасности
  static String getOrigin() {
    return 'mlo.pixeltoo.ru';
  }
}

/// Константы для WebSocket/Socket.IO событий
class WebSocketEvents {
  // Системные события
  static const String connect = 'connect';
  static const String disconnect = 'disconnect';
  static const String error = 'error';
  static const String reconnect = 'reconnect';
  
  static const String mhp2Message = 'mhp2_message';
  static const String mhp2Handshake = 'mhp2_handshake';
  static const String mhp2Response = 'mhp2_response';
  
  // Статус события
  static const String statusUpdate = 'status_update';
  static const String userOnline = 'user_online';
  static const String userOffline = 'user_offline';
  
  // static const String mlsEncrypt = 'mls_encrypt'; // ❌ УДАЛЕНО
  // static const String mlsDecrypt = 'mls_decrypt'; // ❌ УДАЛЕНО
  static const String mlsGenerateKeys = 'mls_generate_keys';
  static const String mlsUploadKeys = 'mls_upload_keys';
  static const String mlsGetBundle = 'mls_get_bundle';
  static const String mlsInitSession = 'mls_init_session';
  static const String mlsCommand = 'mls_command';
  static const String mlsResponse = 'mls_response';
  static const String mlsError = 'mls_error';
  
  // Ping/Pong
  static const String ping = 'ping';
  static const String pong = 'pong';
  static const String serverPing = 'server_ping';
  
  // Клиентские события
  static const String clientReady = 'client_ready';
  static const String clientReadyAck = 'client_ready_ack';
  static const String connectionEstablished = 'connection_established';
}

/// Коды ошибок API
class APIErrorCodes {
  static const String networkError = 'NETWORK_ERROR';
  static const String timeoutError = 'TIMEOUT_ERROR';
  static const String authError = 'AUTH_ERROR';
  static const String tokenExpired = 'TOKEN_EXPIRED';
  static const String rateLimitExceeded = 'RATE_LIMIT_EXCEEDED';
  static const String serverError = 'SERVER_ERROR';
  static const String validationError = 'VALIDATION_ERROR';
  static const String notFoundError = 'NOT_FOUND_ERROR';
  static const String conflictError = 'CONFLICT_ERROR';
  static const String forbiddenError = 'FORBIDDEN_ERROR';
}

/// Константы для шифрования
class EncryptionConstants {
  static const String mlsProtocolVersion = '1.0';
  static const int mlsKeyRotationDays = 7;
  static const int mlsSessionTimeoutDays = 30;
  
  // Размеры ключей
  static const int aesKeySize = 256;
  static const int rsaKeySize = 4096;
  static const int ed25519KeySize = 32;
  static const int x25519KeySize = 32;
  
  // Алгоритмы
  static const String defaultCipher = 'AES-256-GCM';
  static const String defaultHash = 'SHA-256';
  static const String defaultKdf = 'HKDF-SHA256';
}