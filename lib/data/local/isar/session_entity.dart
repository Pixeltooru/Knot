import 'package:isar/isar.dart';

part 'session_entity.g.dart';

/// Isar Entity для хранения сессии и учетных данных
/// Заменяет SharedPreferences/SecureStorage для более надежного хранения
@collection
class SessionEntity {
  Id id = Isar.autoIncrement;

  /// Тип записи (для разных типов данных)
  @Index(unique: true, replace: true)
  late String key;

  /// Значение (зашифрованное для чувствительных данных)
  late String value;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  @Index()
  late DateTime updatedAt;

  /// Флаг: является ли значение зашифрованным
  late bool isEncrypted;

  /// Время истечения (опционально, для токенов)
  DateTime? expiresAt;

  /// Конструктор по умолчанию
  SessionEntity();

  /// Создание записи
  static SessionEntity create({
    required String key,
    required String value,
    bool isEncrypted = false,
    DateTime? expiresAt,
  }) {
    final now = DateTime.now();
    return SessionEntity()
      ..key = key
      ..value = value
      ..isEncrypted = isEncrypted
      ..createdAt = now
      ..updatedAt = now
      ..expiresAt = expiresAt;
  }

  /// Проверка истечения
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }
}

/// Isar Entity для хранения контактов
@collection
class ContactEntity {
  Id id = Isar.autoIncrement;

  /// User ID контакта
  @Index(unique: true, replace: true)
  late String userId;

  /// Отображаемое имя
  late String displayName;

  /// Никнейм
  String? nickname;

  /// Телефон
  String? phone;

  /// URL аватара
  String? avatarUrl;

  /// Статус (online/offline)
  late String status;

  /// Последнее время активности
  DateTime? lastSeen;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  ContactEntity();

  /// Создание записи
  static ContactEntity create({
    required String userId,
    required String displayName,
    String? nickname,
    String? phone,
    String? avatarUrl,
    String status = 'offline',
    DateTime? lastSeen,
  }) {
    final now = DateTime.now();
    return ContactEntity()
      ..userId = userId
      ..displayName = displayName
      ..nickname = nickname
      ..phone = phone
      ..avatarUrl = avatarUrl
      ..status = status
      ..lastSeen = lastSeen
      ..createdAt = now
      ..updatedAt = now;
  }
}

/// Isar Entity для хранения аватаров
@collection
class AvatarEntity {
  Id id = Isar.autoIncrement;

  /// User ID
  @Index(unique: true, replace: true)
  late String userId;

  /// URL аватара
  String? avatarUrl;

  /// Локальный путь к файлу
  String? localPath;

  /// Base64 данные
  String? base64Data;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  AvatarEntity();

  /// Создание записи
  static AvatarEntity create({
    required String userId,
    String? avatarUrl,
    String? localPath,
    String? base64Data,
  }) {
    final now = DateTime.now();
    return AvatarEntity()
      ..userId = userId
      ..avatarUrl = avatarUrl
      ..localPath = localPath
      ..base64Data = base64Data
      ..createdAt = now
      ..updatedAt = now;
  }
}

/// Isar Entity для хранения настроек
@collection
class SettingsEntity {
  Id id = Isar.autoIncrement;

  /// Ключ настройки
  @Index(unique: true, replace: true)
  late String key;

  /// Значение настройки
  late String value;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  SettingsEntity();

  /// Создание записи
  static SettingsEntity create({
    required String key,
    required String value,
  }) {
    final now = DateTime.now();
    return SettingsEntity()
      ..key = key
      ..value = value
      ..createdAt = now
      ..updatedAt = now;
  }
}

/// Isar Entity для хранения кэша
@collection
class CacheEntity {
  Id id = Isar.autoIncrement;

  /// Ключ кэша
  @Index(unique: true, replace: true)
  late String key;

  /// Данные кэша
  late String data;

  /// Время создания
  late DateTime createdAt;

  /// Время истечения
  DateTime? expiresAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  CacheEntity();

  /// Создание записи
  static CacheEntity create({
    required String key,
    required String data,
    DateTime? expiresAt,
  }) {
    final now = DateTime.now();
    return CacheEntity()
      ..key = key
      ..data = data
      ..createdAt = now
      ..expiresAt = expiresAt
      ..updatedAt = now;
  }

  /// Проверка истечения
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }
}

/// Isar Entity для хранения данных синхронизации
@collection
class SyncEntity {
  Id id = Isar.autoIncrement;

  /// Тип синхронизации
  late String syncType;

  /// Данные синхронизации
  late String data;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  SyncEntity();

  /// Создание записи
  static SyncEntity create({
    required String syncType,
    required String data,
  }) {
    final now = DateTime.now();
    return SyncEntity()
      ..syncType = syncType
      ..data = data
      ..createdAt = now
      ..updatedAt = now;
  }
}

/// Isar Entity для хранения настроек уведомлений
@collection
class NotificationSettingsEntity {
  Id id = Isar.autoIncrement;

  /// Тип уведомления
  @Index(unique: true, replace: true)
  late String notificationType;

  /// Включено ли уведомление
  late bool enabled;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  NotificationSettingsEntity();

  /// Создание записи
  static NotificationSettingsEntity create({
    required String notificationType,
    required bool enabled,
  }) {
    final now = DateTime.now();
    return NotificationSettingsEntity()
      ..notificationType = notificationType
      ..enabled = enabled
      ..createdAt = now
      ..updatedAt = now;
  }
}

/// Isar Entity для хранения настроек приватности
@collection
class PrivacySettingsEntity {
  Id id = Isar.autoIncrement;

  /// Тип настройки приватности
  @Index(unique: true, replace: true)
  late String privacyType;

  /// Значение настройки
  late String value;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  PrivacySettingsEntity();

  /// Создание записи
  static PrivacySettingsEntity create({
    required String privacyType,
    required String value,
  }) {
    final now = DateTime.now();
    return PrivacySettingsEntity()
      ..privacyType = privacyType
      ..value = value
      ..createdAt = now
      ..updatedAt = now;
  }
}

/// Isar Entity для хранения данных сессии (из SessionStorage)
@collection
class SessionDataEntity {
  Id id = Isar.autoIncrement;

  /// Идентификатор пользователя
  late String identifier;

  /// Пароль
  late String password;

  /// ID устройства
  late String deviceId;

  /// Токен устройства
  late String deviceToken;

  /// Публичный E2E ключ
  String? publicE2eKey;

  /// Регион
  String? region;

  /// Access токен
  late String accessToken;

  /// Время истечения токена (Unix timestamp)
  late int expiresAt;

  /// ID пользователя
  late String userId;

  /// Время сохранения сессии
  late DateTime savedAt;

  /// Время создания записи
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  SessionDataEntity();

  /// Создание записи
  static SessionDataEntity create({
    required String identifier,
    required String password,
    required String deviceId,
    required String deviceToken,
    String? publicE2eKey,
    String? region,
    required String accessToken,
    required int expiresAt,
    required String userId,
    required DateTime savedAt,
  }) {
    final now = DateTime.now();
    return SessionDataEntity()
      ..identifier = identifier
      ..password = password
      ..deviceId = deviceId
      ..deviceToken = deviceToken
      ..publicE2eKey = publicE2eKey
      ..region = region
      ..accessToken = accessToken
      ..expiresAt = expiresAt
      ..userId = userId
      ..savedAt = savedAt
      ..createdAt = now
      ..updatedAt = now;
  }

  /// Проверка истечения токена
  bool get isTokenExpired {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now >= expiresAt;
  }

  /// Проверка приближения истечения токена
  bool get isTokenExpiringSoon {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final expiringIn = expiresAt - now;
    return expiringIn < 3600; // Менее 1 часа
  }
}

/// Isar Entity для хранения ключей шифрования
@collection
class EncryptionKeyEntity {
  Id id = Isar.autoIncrement;

  /// Тип ключа (public_key, private_key, server_public_key, hive_encryption_key)
  @Index(unique: true, replace: true)
  late String keyType;

  /// Значение ключа (PEM формат для RSA)
  late String keyValue;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Версия ключа (для ротации)
  late int version;

  /// Конструктор по умолчанию
  EncryptionKeyEntity();

  /// Создание записи
  static EncryptionKeyEntity create({
    required String keyType,
    required String keyValue,
    int version = 1,
  }) {
    final now = DateTime.now();
    return EncryptionKeyEntity()
      ..keyType = keyType
      ..keyValue = keyValue
      ..version = version
      ..createdAt = now
      ..updatedAt = now;
  }
}

/// Isar Entity для хранения информации об устройстве
@collection
class DeviceEntity {
  Id id = Isar.autoIncrement;

  /// Device ID (уникальный идентификатор устройства)
  @Index(unique: true, replace: true)
  late String deviceId;

  /// Device Token (для push-уведомлений)
  String? deviceToken;

  /// FCM Token
  String? fcmToken;

  /// Публичный ID устройства
  String? publicId;

  /// Секретный ID устройства
  String? secretId;

  /// Платформа (android, ios, windows, macos, linux, web)
  late String platform;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  DeviceEntity();

  /// Создание записи
  static DeviceEntity create({
    required String deviceId,
    required String platform,
    String? deviceToken,
    String? fcmToken,
    String? publicId,
    String? secretId,
  }) {
    final now = DateTime.now();
    return DeviceEntity()
      ..deviceId = deviceId
      ..platform = platform
      ..deviceToken = deviceToken
      ..fcmToken = fcmToken
      ..publicId = publicId
      ..secretId = secretId
      ..createdAt = now
      ..updatedAt = now;
  }
}

/// Isar Entity для хранения пользовательских данных
@collection
class UserDataEntity {
  Id id = Isar.autoIncrement;

  /// User ID (уникальный идентификатор пользователя)
  @Index(unique: true, replace: true)
  late String oderId;

  /// Логин (телефон или email)
  String? login;

  /// Пароль (зашифрованный)
  String? password;

  /// Unique ID пользователя
  String? uniqueId;

  /// Имя пользователя
  String? displayName;

  /// Аватар URL
  String? avatarUrl;

  /// Профиль в JSON формате
  String? profileJson;

  /// Время создания
  late DateTime createdAt;

  /// Время последнего обновления
  late DateTime updatedAt;

  /// Конструктор по умолчанию
  UserDataEntity();

  /// Создание записи
  static UserDataEntity create({
    required String oderId,
    String? login,
    String? password,
    String? uniqueId,
    String? displayName,
    String? avatarUrl,
    String? profileJson,
  }) {
    final now = DateTime.now();
    return UserDataEntity()
      ..oderId = oderId
      ..login = login
      ..password = password
      ..uniqueId = uniqueId
      ..displayName = displayName
      ..avatarUrl = avatarUrl
      ..profileJson = profileJson
      ..createdAt = now
      ..updatedAt = now;
  }
}

/// Isar Entity для хранения токенов авторизации
@collection
class AuthTokenEntity {
  Id id = Isar.autoIncrement;

  /// Тип токена (access_token, refresh_token, csrf_token)
  @Index(unique: true, replace: true)
  late String tokenType;

  /// Значение токена
  late String tokenValue;

  /// Время создания
  late DateTime createdAt;

  /// Время истечения
  DateTime? expiresAt;

  /// Конструктор по умолчанию
  AuthTokenEntity();

  /// Создание записи
  static AuthTokenEntity create({
    required String tokenType,
    required String tokenValue,
    DateTime? expiresAt,
  }) {
    final now = DateTime.now();
    return AuthTokenEntity()
      ..tokenType = tokenType
      ..tokenValue = tokenValue
      ..createdAt = now
      ..expiresAt = expiresAt;
  }

  /// Проверка истечения
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }
}