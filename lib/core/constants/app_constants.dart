/// Константы приложения MVP Messenger
class AppConstants {
  // API
  static const String apiVersion = 'v1';
  static const int apiTimeout = 30000; // ms
  static const int maxRetries = 3;
  
  // WebSocket
  static const int wsReconnectDelay = 3000; // ms
  static const int wsPingInterval = 30000; // ms
  static const int wsMaxReconnectAttempts = 10;
  
  // Pagination
  static const int messagesPerPage = 50;
  static const int chatsPerPage = 20;
  static const int contactsPerPage = 20;
  
  // Cache
  static const int cacheExpiration = 3600; // seconds
  static const int maxCachedMessages = 1000;
  
  // Media
  static const int maxImageSize = 5 * 1024 * 1024; // 5MB
  static const int maxVideoSize = 50 * 1024 * 1024; // 50MB
  static const int maxAvatarSize = 2 * 1024 * 1024; // 2MB
  
  // Message
  static const int maxMessageLength = 4000;
  static const int typingIndicatorDuration = 3000; // ms
  
  // Call
  static const int callRingDuration = 45000; // ms
  static const int maxCallDuration = 3600000; // 1 hour
  
  static const int rsaKeySize = 2048;
  static const int aesKeySize = 256;
  static const String deviceIdKey = 'device_id';
  static const String privateKeyKey = 'e2e_private_key';
  static const String publicKeyKey = 'e2e_public_key';
  
  // Storage Keys
  static const String authTokenKey = 'auth_token';
  static const String userIdKey = 'user_id';
  static const String refreshTokenKey = 'refresh_token';
  static const String csrfTokenKey = 'csrf_token';
  
  // Validation
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;
  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 32;
  static const int maxBioLength = 200;
  
  // UI
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double borderRadius = 12.0;
  static const double avatarRadius = 20.0;
  
  // Animation
  static const int defaultAnimationDuration = 300; // ms
  static const int fastAnimationDuration = 150; // ms
  static const int slowAnimationDuration = 500; // ms
}

/// Статусы сообщений
enum MessageStatus {
  sending,
  sent,
  delivered,
  read,
  failed,
  rejected,
}

/// Типы сообщений
enum MessageType {
  text,
  image,
  video,
  audio,
  file,
  voice,
  location,
  contact,
  sticker,
  system,
}

/// Типы чатов
enum ChatType {
  private, // Личный чат (DM)
  group, // Групповой чат
  channel, // Канал
}

/// Статусы звонков
enum CallStatus {
  idle,
  ringing,
  connecting,
  connected,
  ended,
  failed,
  rejected,
  missed,
}

/// Типы звонков
enum CallType {
  audio,
  video,
}

/// Статусы пользователя
enum UserStatus {
  online,
  offline,
  away,
  busy,
}

/// Роли в чате
enum ChatRole {
  owner,
  admin,
  member,
}
