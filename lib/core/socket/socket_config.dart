/// Конфигурация Socket.IO подключения для MHP2 протокола
class SocketConfig {
  /// URL сервера Socket.IO
  final String serverUrl;
  
  /// Namespace для подключения
  final String namespace;
  
  /// Автоматическое подключение при создании
  final bool autoConnect;
  
  /// Таймаут подключения в миллисекундах
  final int connectionTimeout;
  
  /// Интервал между попытками переподключения в миллисекундах
  final int reconnectionDelay;
  
  /// Максимальный интервал переподключения в миллисекундах
  final int reconnectionDelayMax;
  
  /// Максимальное количество попыток переподключения
  final int maxReconnectionAttempts;
  
  /// Фактор рандомизации для переподключения
  final double randomizationFactor;
  
  /// Включить логирование
  final bool enableLogging;
  
  /// Дополнительные заголовки
  final Map<String, String> extraHeaders;
  
  /// Параметры запроса
  final Map<String, String> query;
  
  /// Транспорты для подключения (MHP2 требует polling → websocket эскалацию)
  final List<String> transports;
  
  /// User Agent для аутентификации
  final String userAgent;
  
  /// Device ID (16-символьная hex строка)
  final String deviceId;
  
  const SocketConfig({
    required this.serverUrl,
    this.namespace = '/',
    this.autoConnect = false,
    this.connectionTimeout = 20000,
    this.reconnectionDelay = 1000,
    this.reconnectionDelayMax = 5000,
    this.maxReconnectionAttempts = 5,
    this.randomizationFactor = 0.5,
    this.enableLogging = false,
    this.extraHeaders = const {},
    this.query = const {},
    this.transports = const ['polling', 'websocket'], // MHP2 требует эскалацию
    this.userAgent = 'MVP/6.9.6 (flutter; mobile)',
    this.deviceId = '',
  });
  
  /// Создает конфигурацию для разработки (MHP2)
  factory SocketConfig.development({
    String? serverUrl,
    String namespace = '/',
    String? deviceId,
  }) {
    return SocketConfig(
      serverUrl: serverUrl ?? 'https://httpapi.pixeltoo.ru/socket.io',
      namespace: namespace,
      autoConnect: false,
      connectionTimeout: 10000,
      reconnectionDelay: 1000,
      reconnectionDelayMax: 5000,
      maxReconnectionAttempts: 5,
      randomizationFactor: 0.5,
      enableLogging: true,
      transports: ['polling', 'websocket'], // MHP2 эскалация
      userAgent: 'MVP/6.9.6 (flutter; mobile; development)',
      deviceId: deviceId ?? _generateDeviceId(),
    );
  }
  
  /// Создает конфигурацию для продакшена (MHP2)
  factory SocketConfig.production({
    String? serverUrl,
    String namespace = '/',
    String? deviceId,
  }) {
    return SocketConfig(
      serverUrl: serverUrl ?? 'https://httpapi.pixeltoo.ru/socket.io',
      namespace: namespace,
      autoConnect: false,
      connectionTimeout: 20000,
      reconnectionDelay: 2000,
      reconnectionDelayMax: 10000,
      maxReconnectionAttempts: 5,
      randomizationFactor: 0.5,
      enableLogging: false,
      transports: ['polling', 'websocket'], // MHP2 эскалация
      userAgent: 'MVP/6.9.6 (flutter; mobile; production)',
      deviceId: deviceId ?? _generateDeviceId(),
    );
  }
  
  /// Генерирует 16-символьный hex device ID
  static String _generateDeviceId() {
    // В реальном приложении получать из SharedPreferences или генерировать один раз
    return 'a1b2c3d4e5f60789'; // Пример
  }
  
  /// Копирует конфигурацию с изменениями
  SocketConfig copyWith({
    String? serverUrl,
    String? namespace,
    bool? autoConnect,
    int? connectionTimeout,
    int? reconnectionDelay,
    int? reconnectionDelayMax,
    int? maxReconnectionAttempts,
    double? randomizationFactor,
    bool? enableLogging,
    Map<String, String>? extraHeaders,
    Map<String, String>? query,
    List<String>? transports,
    String? userAgent,
    String? deviceId,
  }) {
    return SocketConfig(
      serverUrl: serverUrl ?? this.serverUrl,
      namespace: namespace ?? this.namespace,
      autoConnect: autoConnect ?? this.autoConnect,
      connectionTimeout: connectionTimeout ?? this.connectionTimeout,
      reconnectionDelay: reconnectionDelay ?? this.reconnectionDelay,
      reconnectionDelayMax: reconnectionDelayMax ?? this.reconnectionDelayMax,
      maxReconnectionAttempts: maxReconnectionAttempts ?? this.maxReconnectionAttempts,
      randomizationFactor: randomizationFactor ?? this.randomizationFactor,
      enableLogging: enableLogging ?? this.enableLogging,
      extraHeaders: extraHeaders ?? this.extraHeaders,
      query: query ?? this.query,
      transports: transports ?? this.transports,
      userAgent: userAgent ?? this.userAgent,
      deviceId: deviceId ?? this.deviceId,
    );
  }
}