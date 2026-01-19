import 'dart:math' as math;
import 'package:isar/isar.dart';
import '../../../core/utils/logger.dart';
import 'isar_service.dart';
import 'session_entity.dart';

/// Сервис для хранения сессии и учетных данных в Isar
/// Заменяет SharedPreferences/SecureStorage для более надежного хранения
class IsarSessionStorageService {
  static IsarSessionStorageService? _instance;
  
  /// Singleton instance
  static IsarSessionStorageService get instance {
    _instance ??= IsarSessionStorageService._();
    return _instance!;
  }
  
  IsarSessionStorageService._();
  
  /// Получить Isar instance
  Isar? get _isar => IsarService.instance.isar;
  
  /// Проверка инициализации
  bool get isInitialized => IsarService.instance.isInitialized;
  
  // ============= Общие методы для SessionEntity =============
  
  /// Сохранить значение по ключу
  Future<void> setValue(String key, String value, {bool isEncrypted = false, DateTime? expiresAt}) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save value for key: $key', 'IsarSession');
        return;
      }
      
      final entity = SessionEntity.create(
        key: key,
        value: value,
        isEncrypted: isEncrypted,
        expiresAt: expiresAt,
      );
      
      await _isar!.writeTxn(() async {
        await _isar!.sessionEntitys.put(entity);
      });
      
      AppLogger.d('💾 Saved value for key: $key', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save value for key: $key', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Получить значение по ключу
  Future<String?> getValue(String key) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot get value for key: $key', 'IsarSession');
        return null;
      }
      
      final entity = await _isar!.sessionEntitys
          .filter()
          .keyEqualTo(key)
          .findFirst();
      
      if (entity == null) {
        return null;
      }
      
      // Проверяем истечение
      if (entity.isExpired) {
        AppLogger.d('⏰ Value expired for key: $key', 'IsarSession');
        await deleteValue(key);
        return null;
      }
      
      return entity.value;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get value for key: $key', 'IsarSession', e, stackTrace);
      return null;
    }
  }
  
  /// Удалить значение по ключу
  Future<void> deleteValue(String key) async {
    try {
      if (_isar == null) return;
      
      await _isar!.writeTxn(() async {
        await _isar!.sessionEntitys
            .filter()
            .keyEqualTo(key)
            .deleteAll();
      });
      
      AppLogger.d('🗑️ Deleted value for key: $key', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to delete value for key: $key', 'IsarSession', e, stackTrace);
    }
  }
  
  // ============= Токены авторизации =============
  
  /// Сохранить auth token
  Future<void> saveAuthToken(String token, {DateTime? expiresAt}) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save auth token', 'IsarSession');
        return;
      }
      
      // ✅ КРИТИЧЕСКОЕ: Проверяем что токен является JWT форматом
      final isJwtFormat = token.contains('.') && token.split('.').length == 3;
      
      if (!isJwtFormat) {
        AppLogger.e('❌ [ISAR] Attempting to save non-JWT token as auth_token! Token: ${token.substring(0, math.min(20, token.length))}... (length: ${token.length})', 'IsarSession');
        throw Exception('Invalid token format: not a JWT token');
      }
      
      final entity = AuthTokenEntity.create(
        tokenType: 'access_token',
        tokenValue: token,
        expiresAt: expiresAt,
      );
      
      await _isar!.writeTxn(() async {
        await _isar!.authTokenEntitys.put(entity);
      });
      
      AppLogger.d('💾 Auth token saved', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save auth token', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Получить auth token
  Future<String?> getAuthToken() async {
    try {
      if (_isar == null) return null;
      
      final entity = await _isar!.authTokenEntitys
          .filter()
          .tokenTypeEqualTo('access_token')
          .findFirst();
      
      if (entity == null) return null;
      
      // Проверяем истечение
      if (entity.isExpired) {
        AppLogger.d('⏰ Auth token expired', 'IsarSession');
        await deleteAuthToken();
        return null;
      }
      
      final token = entity.tokenValue;
      
      // ✅ КРИТИЧЕСКОЕ: Проверяем что токен является JWT форматом
      if (token.isNotEmpty) {
        final isJwtFormat = token.contains('.') && token.split('.').length == 3;
        
        if (!isJwtFormat) {
          AppLogger.e('❌ [ISAR] Auth token is not JWT format! Token: ${token.substring(0, math.min(20, token.length))}... (length: ${token.length})', 'IsarSession');
          
          // Удаляем неправильный токен
          await deleteAuthToken();
          return null;
        }
      }
      
      return token;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get auth token', 'IsarSession', e, stackTrace);
      return null;
    }
  }
  
  /// Удалить auth token
  Future<void> deleteAuthToken() async {
    try {
      if (_isar == null) return;
      
      await _isar!.writeTxn(() async {
        await _isar!.authTokenEntitys
            .filter()
            .tokenTypeEqualTo('access_token')
            .deleteAll();
      });
      
      AppLogger.d('🗑️ Auth token deleted', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to delete auth token', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Сохранить refresh token
  Future<void> saveRefreshToken(String token) async {
    try {
      if (_isar == null) return;
      
      final entity = AuthTokenEntity.create(
        tokenType: 'refresh_token',
        tokenValue: token,
      );
      
      await _isar!.writeTxn(() async {
        await _isar!.authTokenEntitys.put(entity);
      });
      
      AppLogger.d('💾 Refresh token saved', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save refresh token', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Получить refresh token
  Future<String?> getRefreshToken() async {
    try {
      if (_isar == null) return null;
      
      final entity = await _isar!.authTokenEntitys
          .filter()
          .tokenTypeEqualTo('refresh_token')
          .findFirst();
      
      return entity?.tokenValue;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get refresh token', 'IsarSession', e, stackTrace);
      return null;
    }
  }
  
  // ============= Ключи шифрования =============
  
  /// Сохранить ключ шифрования
  Future<void> saveEncryptionKey(String keyType, String keyValue, {int version = 1}) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save encryption key: $keyType', 'IsarSession');
        return;
      }
      
      final entity = EncryptionKeyEntity.create(
        keyType: keyType,
        keyValue: keyValue,
        version: version,
      );
      
      await _isar!.writeTxn(() async {
        await _isar!.encryptionKeyEntitys.put(entity);
      });
      
      AppLogger.d('💾 Encryption key saved: $keyType', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save encryption key: $keyType', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Получить ключ шифрования
  Future<String?> getEncryptionKey(String keyType) async {
    try {
      if (_isar == null) return null;
      
      final entity = await _isar!.encryptionKeyEntitys
          .filter()
          .keyTypeEqualTo(keyType)
          .findFirst();
      
      return entity?.keyValue;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get encryption key: $keyType', 'IsarSession', e, stackTrace);
      return null;
    }
  }
  
  /// Сохранить публичный ключ
  Future<void> savePublicKey(String key) async {
    await saveEncryptionKey('public_key', key);
  }
  
  /// Получить публичный ключ
  Future<String?> getPublicKey() async {
    return await getEncryptionKey('public_key');
  }
  
  /// Сохранить приватный ключ
  Future<void> savePrivateKey(String key) async {
    await saveEncryptionKey('private_key', key);
  }
  
  /// Получить приватный ключ
  Future<String?> getPrivateKey() async {
    return await getEncryptionKey('private_key');
  }
  
  // ============= Данные устройства =============
  
  /// Сохранить данные устройства
  Future<void> saveDeviceData({
    required String deviceId,
    required String platform,
    String? deviceToken,
    String? fcmToken,
    String? publicId,
    String? secretId,
  }) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save device data', 'IsarSession');
        return;
      }
      
      final entity = DeviceEntity.create(
        deviceId: deviceId,
        platform: platform,
        deviceToken: deviceToken,
        fcmToken: fcmToken,
        publicId: publicId,
        secretId: secretId,
      );
      
      await _isar!.writeTxn(() async {
        await _isar!.deviceEntitys.put(entity);
      });
      
      AppLogger.d('💾 Device data saved: ${deviceId.substring(0, 4)}...', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save device data', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Получить данные устройства
  Future<DeviceEntity?> getDeviceData() async {
    try {
      if (_isar == null) return null;
      
      return await _isar!.deviceEntitys.where().findFirst();
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get device data', 'IsarSession', e, stackTrace);
      return null;
    }
  }
  
  /// Получить device ID
  Future<String?> getDeviceId() async {
    final device = await getDeviceData();
    return device?.deviceId;
  }
  
  /// Обновить FCM token
  Future<void> updateFcmToken(String fcmToken) async {
    try {
      if (_isar == null) return;
      
      final device = await getDeviceData();
      if (device != null) {
        device.fcmToken = fcmToken;
        device.updatedAt = DateTime.now();
        
        await _isar!.writeTxn(() async {
          await _isar!.deviceEntitys.put(device);
        });
        
        AppLogger.d('💾 FCM token updated', 'IsarSession');
      }
    } catch (e, stackTrace) {
      AppLogger.e('Failed to update FCM token', 'IsarSession', e, stackTrace);
    }
  }
  
  // ============= Данные пользователя =============
  
  /// Сохранить данные пользователя
  Future<void> saveUserData({
    required String oderId,
    String? login,
    String? password,
    String? uniqueId,
    String? displayName,
    String? avatarUrl,
    String? profileJson,
  }) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save user data', 'IsarSession');
        return;
      }
      
      final entity = UserDataEntity.create(
        oderId: oderId,
        login: login,
        password: password,
        uniqueId: uniqueId,
        displayName: displayName,
        avatarUrl: avatarUrl,
        profileJson: profileJson,
      );
      
      await _isar!.writeTxn(() async {
        await _isar!.userDataEntitys.put(entity);
      });
      
      AppLogger.d('💾 User data saved: $oderId', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save user data', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Получить данные пользователя
  Future<UserDataEntity?> getUserData() async {
    try {
      if (_isar == null) return null;
      
      return await _isar!.userDataEntitys.where().findFirst();
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get user data', 'IsarSession', e, stackTrace);
      return null;
    }
  }
  
  /// Получить user ID
  Future<String?> getUserId() async {
    final user = await getUserData();
    return user?.oderId;
  }
  
  /// Получить логин
  Future<String?> getLogin() async {
    final user = await getUserData();
    return user?.login;
  }
  
  /// Получить пароль
  Future<String?> getPassword() async {
    final user = await getUserData();
    return user?.password;
  }
  
  /// Сохранить логин и пароль
  Future<void> saveCredentials(String oderId, String login, String password) async {
    try {
      if (_isar == null) return;
      
      // Проверяем есть ли уже запись
      var user = await getUserData();
      
      if (user != null) {
        user.login = login;
        user.password = password;
        user.updatedAt = DateTime.now();
      } else {
        user = UserDataEntity.create(
          oderId: oderId,
          login: login,
          password: password,
        );
      }
      
      await _isar!.writeTxn(() async {
        await _isar!.userDataEntitys.put(user!);
      });
      
      AppLogger.d('💾 Credentials saved for user: $oderId', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save credentials', 'IsarSession', e, stackTrace);
    }
  }
  
  // ============= Полная сессия =============
  
  /// Сохранить полную сессию
  Future<void> saveFullSession({
    required String oderId,
    required String login,
    required String password,
    required String authToken,
    required String deviceId,
    required String platform,
    String? deviceToken,
    String? refreshToken,
    String? publicKey,
    String? privateKey,
  }) async {
    try {
      // Сохраняем данные пользователя
      await saveUserData(
        oderId: oderId,
        login: login,
        password: password,
      );
      
      // Сохраняем токены
      await saveAuthToken(authToken);
      if (refreshToken != null) {
        await saveRefreshToken(refreshToken);
      }
      
      // Сохраняем данные устройства
      await saveDeviceData(
        deviceId: deviceId,
        platform: platform,
        deviceToken: deviceToken,
      );
      
      // Сохраняем ключи шифрования
      if (publicKey != null) {
        await savePublicKey(publicKey);
      }
      if (privateKey != null) {
        await savePrivateKey(privateKey);
      }
      
      AppLogger.i('✅ Full session saved successfully', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save full session', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Проверить наличие полной сессии
  Future<bool> hasFullSession() async {
    try {
      final authToken = await getAuthToken();
      final userId = await getUserId();
      final deviceId = await getDeviceId();
      
      return authToken != null && 
             authToken.isNotEmpty && 
             userId != null && 
             userId.isNotEmpty &&
             deviceId != null &&
             deviceId.isNotEmpty;
    } catch (e) {
      AppLogger.e('Failed to check session', 'IsarSession', e);
      return false;
    }
  }
  
  // ============= Очистка данных =============
  
  /// Очистить все данные сессии
  Future<void> clearAll() async {
    try {
      if (_isar == null) return;
      
      await _isar!.writeTxn(() async {
        await _isar!.sessionEntitys.clear();
        await _isar!.authTokenEntitys.clear();
        await _isar!.encryptionKeyEntitys.clear();
        await _isar!.deviceEntitys.clear();
        await _isar!.userDataEntitys.clear();
      });
      
      AppLogger.i('🗑️ All session data cleared', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to clear all session data', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Очистить только токены (при logout)
  Future<void> clearTokens() async {
    try {
      if (_isar == null) return;
      
      await _isar!.writeTxn(() async {
        await _isar!.authTokenEntitys.clear();
      });
      
      AppLogger.d('🗑️ Tokens cleared', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to clear tokens', 'IsarSession', e, stackTrace);
    }
  }
  
  /// Очистить учетные данные
  Future<void> clearCredentials() async {
    try {
      if (_isar == null) return;

      final user = await getUserData();
      if (user != null) {
        user.login = null;
        user.password = null;
        user.updatedAt = DateTime.now();

        await _isar!.writeTxn(() async {
          await _isar!.userDataEntitys.put(user);
        });
      }

      AppLogger.d('🗑️ Credentials cleared', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to clear credentials', 'IsarSession', e, stackTrace);
    }
  }

  // ============= Контакты =============

  /// Сохранить контакт
  Future<void> saveContact({
    required String userId,
    required String displayName,
    String? nickname,
    String? phone,
    String? avatarUrl,
    String status = 'offline',
    DateTime? lastSeen,
  }) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save contact', 'IsarSession');
        return;
      }

      final entity = ContactEntity.create(
        userId: userId,
        displayName: displayName,
        nickname: nickname,
        phone: phone,
        avatarUrl: avatarUrl,
        status: status,
        lastSeen: lastSeen,
      );

      await _isar!.writeTxn(() async {
        await _isar!.contactEntitys.put(entity);
      });

      AppLogger.d('💾 Contact saved: $userId', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save contact: $userId', 'IsarSession', e, stackTrace);
    }
  }

  /// Получить контакт по userId
  Future<ContactEntity?> getContact(String userId) async {
    try {
      if (_isar == null) return null;

      return await _isar!.contactEntitys
          .filter()
          .userIdEqualTo(userId)
          .findFirst();
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get contact: $userId', 'IsarSession', e, stackTrace);
      return null;
    }
  }

  /// Получить все контакты
  Future<List<ContactEntity>> getAllContacts() async {
    try {
      if (_isar == null) return [];

      return await _isar!.contactEntitys.where().findAll();
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get all contacts', 'IsarSession', e, stackTrace);
      return [];
    }
  }

  /// Удалить контакт
  Future<void> deleteContact(String userId) async {
    try {
      if (_isar == null) return;

      await _isar!.writeTxn(() async {
        await _isar!.contactEntitys
            .filter()
            .userIdEqualTo(userId)
            .deleteAll();
      });

      AppLogger.d('🗑️ Contact deleted: $userId', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to delete contact: $userId', 'IsarSession', e, stackTrace);
    }
  }

  // ============= Аватарки =============

  /// Сохранить аватар
  Future<void> saveAvatar({
    required String userId,
    String? avatarUrl,
    String? localPath,
    String? base64Data,
  }) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save avatar', 'IsarSession');
        return;
      }

      final entity = AvatarEntity.create(
        userId: userId,
        avatarUrl: avatarUrl,
        localPath: localPath,
        base64Data: base64Data,
      );

      await _isar!.writeTxn(() async {
        await _isar!.avatarEntitys.put(entity);
      });

      AppLogger.d('💾 Avatar saved: $userId', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save avatar: $userId', 'IsarSession', e, stackTrace);
    }
  }

  /// Получить аватар по userId
  Future<AvatarEntity?> getAvatar(String userId) async {
    try {
      if (_isar == null) return null;

      return await _isar!.avatarEntitys
          .filter()
          .userIdEqualTo(userId)
          .findFirst();
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get avatar: $userId', 'IsarSession', e, stackTrace);
      return null;
    }
  }

  // ============= Настройки =============

  /// Сохранить настройку
  Future<void> saveSetting(String key, dynamic value) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save setting: $key', 'IsarSession');
        return;
      }

      final entity = SettingsEntity.create(
        key: key,
        value: value,
      );

      await _isar!.writeTxn(() async {
        await _isar!.settingsEntitys.put(entity);
      });

      AppLogger.d('💾 Setting saved: $key', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save setting: $key', 'IsarSession', e, stackTrace);
    }
  }

  /// Получить настройку
  Future<String?> getSetting(String key) async {
    try {
      if (_isar == null) return null;

      final entity = await _isar!.settingsEntitys
          .filter()
          .keyEqualTo(key)
          .findFirst();

      return entity?.value;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get setting: $key', 'IsarSession', e, stackTrace);
      return null;
    }
  }

  // ============= Кэш =============

  /// Сохранить кэшированные данные
  Future<void> saveCache(String key, String data, {DateTime? expiresAt}) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save cache: $key', 'IsarSession');
        return;
      }

      final entity = CacheEntity.create(
        key: key,
        data: data,
        expiresAt: expiresAt,
      );

      await _isar!.writeTxn(() async {
        await _isar!.cacheEntitys.put(entity);
      });

      AppLogger.d('💾 Cache saved: $key', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save cache: $key', 'IsarSession', e, stackTrace);
    }
  }

  /// Получить кэшированные данные
  Future<String?> getCache(String key) async {
    try {
      if (_isar == null) return null;

      final entity = await _isar!.cacheEntitys
          .filter()
          .keyEqualTo(key)
          .findFirst();

      if (entity == null) return null;

      // Проверяем истечение
      if (entity.isExpired) {
        AppLogger.d('⏰ Cache expired for key: $key', 'IsarSession');
        await deleteCache(key);
        return null;
      }

      return entity.data;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get cache: $key', 'IsarSession', e, stackTrace);
      return null;
    }
  }

  /// Удалить кэш
  Future<void> deleteCache(String key) async {
    try {
      if (_isar == null) return;

      await _isar!.writeTxn(() async {
        await _isar!.cacheEntitys
            .filter()
            .keyEqualTo(key)
            .deleteAll();
      });

      AppLogger.d('🗑️ Cache deleted: $key', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to delete cache: $key', 'IsarSession', e, stackTrace);
    }
  }

  // ============= Синхронизация =============

  /// Сохранить данные синхронизации
  Future<void> saveSyncData(String syncType, String data) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save sync data: $syncType', 'IsarSession');
        return;
      }

      final entity = SyncEntity.create(
        syncType: syncType,
        data: data,
      );

      await _isar!.writeTxn(() async {
        await _isar!.syncEntitys.put(entity);
      });

      AppLogger.d('💾 Sync data saved: $syncType', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save sync data: $syncType', 'IsarSession', e, stackTrace);
    }
  }

  /// Получить данные синхронизации
  Future<List<SyncEntity>> getSyncData(String syncType) async {
    try {
      if (_isar == null) return [];

      return await _isar!.syncEntitys
          .filter()
          .syncTypeEqualTo(syncType)
          .findAll();
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get sync data: $syncType', 'IsarSession', e, stackTrace);
      return [];
    }
  }

  /// Очистить данные синхронизации
  Future<void> clearSyncData(String syncType) async {
    try {
      if (_isar == null) return;

      await _isar!.writeTxn(() async {
        await _isar!.syncEntitys
            .filter()
            .syncTypeEqualTo(syncType)
            .deleteAll();
      });

      AppLogger.d('🗑️ Sync data cleared: $syncType', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to clear sync data: $syncType', 'IsarSession', e, stackTrace);
    }
  }

  // ============= Настройки уведомлений =============

  /// Сохранить настройку уведомлений
  Future<void> saveNotificationSetting(String notificationType, bool enabled) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save notification setting: $notificationType', 'IsarSession');
        return;
      }

      final entity = NotificationSettingsEntity.create(
        notificationType: notificationType,
        enabled: enabled,
      );

      await _isar!.writeTxn(() async {
        await _isar!.notificationSettingsEntitys.put(entity);
      });

      AppLogger.d('💾 Notification setting saved: $notificationType', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save notification setting: $notificationType', 'IsarSession', e, stackTrace);
    }
  }

  /// Получить настройку уведомлений
  Future<bool?> getNotificationSetting(String notificationType) async {
    try {
      if (_isar == null) return null;

      final entity = await _isar!.notificationSettingsEntitys
          .filter()
          .notificationTypeEqualTo(notificationType)
          .findFirst();

      return entity?.enabled;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get notification setting: $notificationType', 'IsarSession', e, stackTrace);
      return null;
    }
  }

  // ============= Настройки приватности =============

  /// Сохранить настройку приватности
  Future<void> savePrivacySetting(String privacyType, String value) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save privacy setting: $privacyType', 'IsarSession');
        return;
      }

      final entity = PrivacySettingsEntity.create(
        privacyType: privacyType,
        value: value,
      );

      await _isar!.writeTxn(() async {
        await _isar!.privacySettingsEntitys.put(entity);
      });

      AppLogger.d('💾 Privacy setting saved: $privacyType', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save privacy setting: $privacyType', 'IsarSession', e, stackTrace);
    }
  }

  /// Получить настройку приватности
  Future<String?> getPrivacySetting(String privacyType) async {
    try {
      if (_isar == null) return null;

      final entity = await _isar!.privacySettingsEntitys
          .filter()
          .privacyTypeEqualTo(privacyType)
          .findFirst();

      return entity?.value;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get privacy setting: $privacyType', 'IsarSession', e, stackTrace);
      return null;
    }
  }

  // ============= Сессии (из SessionStorage) =============

  /// Сохранить сессию
  Future<void> saveSessionData({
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
  }) async {
    try {
      if (_isar == null) {
        AppLogger.w('⚠️ Isar not initialized, cannot save session data', 'IsarSession');
        return;
      }

      final entity = SessionDataEntity.create(
        identifier: identifier,
        password: password,
        deviceId: deviceId,
        deviceToken: deviceToken,
        publicE2eKey: publicE2eKey,
        region: region,
        accessToken: accessToken,
        expiresAt: expiresAt,
        userId: userId,
        savedAt: savedAt,
      );

      await _isar!.writeTxn(() async {
        await _isar!.sessionDataEntitys.put(entity);
      });

      AppLogger.d('💾 Session data saved: $userId', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save session data', 'IsarSession', e, stackTrace);
    }
  }

  /// Получить сессию
  Future<SessionDataEntity?> getSessionData() async {
    try {
      if (_isar == null) return null;

      return await _isar!.sessionDataEntitys.where().findFirst();
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get session data', 'IsarSession', e, stackTrace);
      return null;
    }
  }

  /// Проверить наличие сессии
  Future<bool> hasSessionData() async {
    try {
      if (_isar == null) return false;

      final count = await _isar!.sessionDataEntitys.count();
      return count > 0;
    } catch (e) {
      AppLogger.e('Failed to check session data existence', 'IsarSession', e);
      return false;
    }
  }

  /// Очистить сессию
  Future<void> clearSessionData() async {
    try {
      if (_isar == null) return;

      await _isar!.writeTxn(() async {
        await _isar!.sessionDataEntitys.clear();
      });

      AppLogger.d('🗑️ Session data cleared', 'IsarSession');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to clear session data', 'IsarSession', e, stackTrace);
    }
  }
}