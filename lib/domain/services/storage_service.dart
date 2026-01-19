import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/logger.dart';
import '../../core/utils/token_validator.dart';
import '../../data/local/isar/isar_session_storage_service.dart';
import '../../data/local/isar/isar_service.dart';

/// Новый сервис хранения данных с поддержкой сессий и шифрования
/// Использует только Isar как основное хранилище
class StorageServiceExtended {
  /// Isar сервис для хранения всех данных
  IsarSessionStorageService get _isarSession => IsarSessionStorageService.instance;

  /// Проверка доступности Isar
  bool get _isIsarAvailable => IsarService.instance.isInitialized;

  /// In-memory кэш для RSA ключей
  static String? _cachedPublicKey;
  static String? _cachedPrivateKey;
  static bool _keysLoadedFromStorage = false;

  StorageServiceExtended();

  // ============= Основные методы =============

  /// Сохранение токена авторизации
  Future<void> saveAuthToken(String token) async {
    if (!_isIsarAvailable) {
      AppLogger.w('⚠️ Isar not available, trying SharedPreferences fallback', 'Storage');
      
      // Fallback к SharedPreferences
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        AppLogger.d('✅ Auth token saved to SharedPreferences fallback', 'Storage');
        return;
      } catch (e) {
        AppLogger.e('❌ SharedPreferences fallback save failed: $e', 'Storage');
        throw Exception('Cannot save auth token: both Isar and SharedPreferences failed');
      }
    }

    // ✅ КРИТИЧЕСКОЕ: Валидируем JWT токен перед сохранением
    if (!TokenValidator.validateJWTForAuth(token, context: 'saveAuthToken')) {
      throw Exception('Invalid JWT token format');
    }

    await _isarSession.saveAuthToken(token);
    AppLogger.d('✅ Auth token saved to Isar', 'Storage');
  }

  /// Получение токена авторизации
  Future<String?> getAuthToken() async {
    if (!_isIsarAvailable) {
      AppLogger.w('⚠️ Isar not available, trying SharedPreferences fallback', 'Storage');
      
      // Fallback к SharedPreferences
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('auth_token');
        if (token != null && token.isNotEmpty) {
          // Reduced logging noise - only log in debug mode
          if (kDebugMode) {
            AppLogger.d('✅ Auth token loaded from SharedPreferences fallback', 'Storage');
          }
          return token;
        }
      } catch (e) {
        AppLogger.e('❌ SharedPreferences fallback failed: $e', 'Storage');
      }
      
      return null;
    }

    final token = await _isarSession.getAuthToken();
    if (token != null && token.isNotEmpty) {
      AppLogger.d('✅ Auth token loaded from Isar', 'Storage');
      return token;
    }
    return null;
  }

  /// Сохранение refresh токена
  Future<void> saveRefreshToken(String? token) async {
    if (token != null && _isIsarAvailable) {
      await _isarSession.saveRefreshToken(token);
      AppLogger.d('✅ Refresh token saved to Isar', 'Storage');
    }
  }

  /// Получение refresh токена
  Future<String?> getRefreshToken() async {
    if (!_isIsarAvailable) {
      AppLogger.w('⚠️ Isar not available, trying SharedPreferences fallback', 'Storage');
      
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('refresh_token');
        if (token != null && token.isNotEmpty) {
          AppLogger.d('✅ Refresh token loaded from SharedPreferences fallback', 'Storage');
          return token;
        }
      } catch (e) {
        AppLogger.e('❌ SharedPreferences fallback failed: $e', 'Storage');
      }
      
      return null;
    }
    
    return await _isarSession.getRefreshToken();
  }

  /// Сохранение ID сессии
  Future<void> saveSessionId(String sessionId) async {
    if (!_isIsarAvailable) return;
    await _isarSession.setValue('session_id', sessionId);
    AppLogger.d('✅ Session ID saved to Isar', 'Storage');
  }

  /// Получение ID сессии
  Future<String?> getSessionId() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getValue('session_id');
  }

  /// Проверка валидности сессии
  Future<bool> isSessionValid() async {
    final sessionId = await getSessionId();
    return sessionId != null && sessionId.isNotEmpty;
  }

  // ============= User данные =============

  /// Сохранение ID пользователя
  Future<void> saveUserId(String oderId) async {
    if (!_isIsarAvailable) return;
    await _isarSession.saveUserData(oderId: oderId);
    AppLogger.d('✅ User ID saved to Isar', 'Storage');
  }

  /// ✅ НОВОЕ: Сохранение данных пользователя с uniqueId
  Future<void> saveUserData({
    required String oderId,
    String? uniqueId,
    String? displayName,
    String? avatarUrl,
  }) async {
    if (!_isIsarAvailable) return;
    await _isarSession.saveUserData(
      oderId: oderId,
      uniqueId: uniqueId,
      displayName: displayName,
      avatarUrl: avatarUrl,
    );
    AppLogger.d('✅ User data saved to Isar (uniqueId: $uniqueId)', 'Storage');
  }

  /// Получение ID пользователя
  Future<String?> getUserId() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getUserId();
  }

  /// Получение unique ID пользователя
  Future<String?> getUserUniqueId() async {
    if (!_isIsarAvailable) return null;
    final user = await _isarSession.getUserData();
    AppLogger.d('🔍 [DEBUG] getUserUniqueId: user data = ${user?.toString()}, uniqueId = ${user?.uniqueId}', 'Storage');
    return user?.uniqueId;
  }

  /// ✅ НОВОЕ: Принудительное обновление uniqueId из API
  Future<void> updateUniqueIdFromAPI() async {
    if (!_isIsarAvailable) return;
    
    try {
      // Получаем текущие данные пользователя
      final user = await _isarSession.getUserData();
      if (user == null) return;
      
      // Если uniqueId уже есть, не обновляем
      if (user.uniqueId != null && user.uniqueId!.isNotEmpty) {
        AppLogger.d('✅ UniqueId already exists: ${user.uniqueId}', 'Storage');
        return;
      }
      
      AppLogger.i('🔄 Updating uniqueId from API...', 'Storage');
      
      // Здесь можно добавить API запрос для получения uniqueId
      // Пока используем oderId как fallback
      if (user.oderId.isNotEmpty) {
        await _isarSession.saveUserData(
          oderId: user.oderId,
          uniqueId: user.oderId, // Используем oderId как uniqueId
          login: user.login,
          password: user.password,
          displayName: user.displayName,
          avatarUrl: user.avatarUrl,
          profileJson: user.profileJson,
        );
        AppLogger.i('✅ UniqueId updated from oderId: ${user.oderId}', 'Storage');
      }
    } catch (e) {
      AppLogger.e('❌ Failed to update uniqueId from API', 'Storage', e);
    }
  }

  // ============= Device данные =============

  /// Сохранение данных устройства
  Future<void> saveDeviceId(String deviceId) async {
    if (!_isIsarAvailable) return;

    final platform = _getPlatformName();
    await _isarSession.saveDeviceData(
      deviceId: deviceId,
      platform: platform,
    );
    AppLogger.d('✅ Device ID saved to Isar', 'Storage');
  }

  /// Получение device ID
  Future<String?> getDeviceId() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getDeviceId();
  }

  /// Сохранение device token
  Future<void> saveDeviceToken(String token) async {
    if (!_isIsarAvailable) return;

    // Используем метод из isarSession для обновления FCM token
    await _isarSession.updateFcmToken(token);
    AppLogger.d('✅ Device token saved to Isar', 'Storage');
  }

  /// Получение device token
  Future<String?> getDeviceToken() async {
    if (!_isIsarAvailable) return null;
    final device = await _isarSession.getDeviceData();
    // deviceToken может быть пустым, используем fcmToken как device_token
    return device?.deviceToken ?? device?.fcmToken;
  }

  /// Получение названия платформы
  String _getPlatformName() {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isLinux) return 'linux';
    return 'unknown';
  }

  // ============= Ключи шифрования =============

  /// Сохранение приватного ключа
  Future<void> savePrivateKey(String key) async {
    _cachedPrivateKey = key;
    _keysLoadedFromStorage = true;

    if (_isIsarAvailable) {
      await _isarSession.savePrivateKey(key);
      AppLogger.d('✅ Private key saved to Isar', 'Storage');
    }
  }

  /// Получение приватного ключа
  Future<String?> getPrivateKey() async {
    if (_cachedPrivateKey != null) {
      return _cachedPrivateKey;
    }

    if (_isIsarAvailable) {
      final key = await _isarSession.getPrivateKey();
      if (key != null && key.isNotEmpty) {
        _cachedPrivateKey = key;
        _keysLoadedFromStorage = true;
        return key;
      }
    }

    return null;
  }

  /// Сохранение публичного ключа
  Future<void> savePublicKey(String key) async {
    _cachedPublicKey = key;
    _keysLoadedFromStorage = true;

    if (_isIsarAvailable) {
      await _isarSession.savePublicKey(key);
      AppLogger.d('✅ Public key saved to Isar', 'Storage');
    }
  }

  /// Получение публичного ключа
  Future<String?> getPublicKey() async {
    if (_cachedPublicKey != null) {
      return _cachedPublicKey;
    }

    if (_isIsarAvailable) {
      final key = await _isarSession.getPublicKey();
      if (key != null && key.isNotEmpty) {
        _cachedPublicKey = key;
        _keysLoadedFromStorage = true;
        return key;
      }
    }

    return null;
  }

  /// Проверка, были ли ключи загружены из storage
  bool get keysLoadedFromStorage => _keysLoadedFromStorage;

  /// Проверка, есть ли ключи в кэше
  bool get hasKeysInCache => _cachedPublicKey != null && _cachedPrivateKey != null;

  /// Очищает кэш ключей
  void clearKeyCache() {
    _cachedPublicKey = null;
    _cachedPrivateKey = null;
    _keysLoadedFromStorage = false;
    AppLogger.d('🗑️ Key cache cleared', 'Storage');
  }

  // ============= Настройки =============

  /// Сохранение выбранного региона
  Future<void> saveSelectedRegion(String region) async {
    if (_isIsarAvailable) {
      await _isarSession.saveSetting('selected_region', region);
    }
  }

  /// Получение выбранного региона
  Future<String?> getSelectedRegion() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getSetting('selected_region');
  }

  /// Сохранение выбранного протокола шифрования
  Future<void> saveEncryptionProtocol(String protocol) async {
    if (_isIsarAvailable) {
      await _isarSession.saveSetting('encryption_protocol', protocol);
    }
  }

  /// Получение выбранного протокола шифрования
  Future<String> getEncryptionProtocol() async {
    if (!_isIsarAvailable) return 'rsa_aes';
    final protocol = await _isarSession.getSetting('encryption_protocol');
    return protocol ?? 'rsa_aes';
  }

  // ============= Кэширование профиля =============

  /// Сохранение кешированного профиля
  Future<void> saveCachedProfile(String profileJson) async {
    if (_isIsarAvailable) {
      final expiresAt = DateTime.now().add(const Duration(hours: 24));
      await _isarSession.saveCache('cached_profile', profileJson, expiresAt: expiresAt);
    }
  }

  /// Получение кешированного профиля
  Future<String?> getCachedProfile() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getCache('cached_profile');
  }

  // ============= Синхронизация =============

  /// Сохранение времени последней синхронизации
  Future<void> saveLastSyncTime(DateTime time) async {
    if (_isIsarAvailable) {
      await _isarSession.saveSetting('last_sync_time', time.toIso8601String());
    }
  }

  /// Получение времени последней синхронизации
  Future<DateTime?> getLastSyncTime() async {
    if (!_isIsarAvailable) return null;
    final timeStr = await _isarSession.getSetting('last_sync_time');
    return timeStr != null ? DateTime.tryParse(timeStr) : null;
  }

  /// Сохранение данных для фоновой синхронизации
  Future<void> savePendingSyncData(String type, Map<String, dynamic> data) async {
    if (!_isIsarAvailable) return;

    final syncData = {
      ...data,
      'timestamp': DateTime.now().toIso8601String(),
    };

    await _isarSession.saveSyncData(type, json.encode(syncData));
  }

  /// Получение данных для фоновой синхронизации
  Future<List<Map<String, dynamic>>> getPendingSyncData(String type) async {
    if (!_isIsarAvailable) return [];

    final syncEntities = await _isarSession.getSyncData(type);
    return syncEntities.map((entity) {
      try {
        return Map<String, dynamic>.from(json.decode(entity.data));
      } catch (e) {
        return <String, dynamic>{};
      }
    }).toList();
  }

  /// Очистка данных для фоновой синхронизации
  Future<void> clearPendingSyncData(String type) async {
    if (_isIsarAvailable) {
      await _isarSession.clearSyncData(type);
    }
  }

  // ============= Контакты =============

  /// Сохранение контакта
  Future<void> saveContact({
    required String userId,
    required String displayName,
    String? nickname,
    String? phone,
    String? avatarUrl,
    String status = 'offline',
    DateTime? lastSeen,
  }) async {
    if (_isIsarAvailable) {
      await _isarSession.saveContact(
        userId: userId,
        displayName: displayName,
        nickname: nickname,
        phone: phone,
        avatarUrl: avatarUrl,
        status: status,
        lastSeen: lastSeen,
      );
    }
  }

  /// Получение контакта
  Future<String?> getContact(String userId) async {
    if (!_isIsarAvailable) return null;
    final contact = await _isarSession.getContact(userId);
    return contact?.displayName;
  }

  /// Получение всех контактов
  Future<List<String>> getAllContacts() async {
    if (!_isIsarAvailable) return [];
    final contacts = await _isarSession.getAllContacts();
    return contacts.map((c) => c.displayName).toList();
  }

  // ============= Аватарки =============

  /// Сохранение аватара
  Future<void> saveAvatar({
    required String userId,
    String? avatarUrl,
    String? localPath,
    String? base64Data,
  }) async {
    if (_isIsarAvailable) {
      await _isarSession.saveAvatar(
        userId: userId,
        avatarUrl: avatarUrl,
        localPath: localPath,
        base64Data: base64Data,
      );
    }
  }

  /// Получение аватара
  Future<String?> getAvatar(String userId) async {
    if (!_isIsarAvailable) return null;
    final avatar = await _isarSession.getAvatar(userId);
    return avatar?.avatarUrl ?? avatar?.localPath ?? avatar?.base64Data;
  }

  // ============= Настройки уведомлений =============

  /// Сохранение настройки уведомлений
  Future<void> saveNotificationSetting(String type, bool enabled) async {
    if (_isIsarAvailable) {
      await _isarSession.saveNotificationSetting(type, enabled);
    }
  }

  /// Получение настройки уведомлений
  Future<bool?> getNotificationSetting(String type) async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getNotificationSetting(type);
  }

  // ============= Настройки приватности =============

  /// Сохранение настройки приватности
  Future<void> savePrivacySetting(String type, String value) async {
    if (_isIsarAvailable) {
      await _isarSession.savePrivacySetting(type, value);
    }
  }

  /// Получение настройки приватности
  Future<String?> getPrivacySetting(String type) async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getPrivacySetting(type);
  }

  // ============= Полная сессия =============

  /// Сохранение полной сессии
  Future<void> saveFullSession({
    required String login,
    required String password,
    required String authToken,
    required String oderId,
    required String deviceId,
    String? deviceToken,
    String? refreshToken,
    String? publicKey,
    String? privateKey,
  }) async {
    if (!_isIsarAvailable) return;

    final platform = _getPlatformName();
    await _isarSession.saveFullSession(
      oderId: oderId,
      login: login,
      password: password,
      authToken: authToken,
      deviceId: deviceId,
      platform: platform,
      deviceToken: deviceToken,
      refreshToken: refreshToken,
      publicKey: publicKey,
      privateKey: privateKey,
    );
    AppLogger.i('✅ Full session saved to Isar', 'Storage');
  }

  /// Получение полной сессии
  Future<Map<String, String?>> getFullSession() async {
    if (!_isIsarAvailable) return {};

    final login = await _isarSession.getLogin();
    final password = await _isarSession.getPassword();
    final authToken = await getAuthToken();
    final userId = await getUserId();
    final deviceId = await getDeviceId();
    final deviceToken = await getDeviceToken();
    final refreshToken = await getRefreshToken();
    final sessionId = await getSessionId();
    final publicKey = await getPublicKey();
    final privateKey = await getPrivateKey();

    return {
      'login': login,
      'password': password,
      'authToken': authToken,
      'userId': userId,
      'deviceId': deviceId,
      'deviceToken': deviceToken,
      'refreshToken': refreshToken,
      'sessionId': sessionId,
      'publicKey': publicKey,
      'privateKey': privateKey,
    };
  }

  /// Проверка наличия сохраненной сессии
  Future<bool> hasFullSession() async {
    if (!_isIsarAvailable) return false;
    return await _isarSession.hasFullSession();
  }

  // ============= Очистка данных =============

  /// Полная очистка всех данных
  Future<void> clearAll() async {
    if (_isIsarAvailable) {
      await _isarSession.clearAll();
      AppLogger.i('🗑️ All Isar data cleared', 'Storage');
    }

    // Очищаем кэш ключей
    clearKeyCache();
  }

  /// Очистка данных сессии
  Future<void> clearSession() async {
    if (_isIsarAvailable) {
      await _isarSession.clearTokens();
      await _isarSession.clearCredentials();
    }

    // Очищаем кэш ключей
    clearKeyCache();

    AppLogger.i('✅ Session data cleared', 'Storage');
  }

  /// Очистка учетных данных
  Future<void> clearCredentials() async {
    if (_isIsarAvailable) {
      await _isarSession.clearCredentials();
    }
  }

  // ============= Устаревшие методы для совместимости =============

  /// Сохранение произвольных данных (для совместимости)
  Future<void> saveData(String key, String value) async {
    if (_isIsarAvailable) {
      await _isarSession.setValue(key, value);
    }
  }

  /// Получение произвольных данных (для совместимости)
  Future<String?> getData(String key) async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getValue(key);
  }

  /// Удаление произвольных данных (для совместимости)
  Future<void> deleteData(String key) async {
    if (_isIsarAvailable) {
      await _isarSession.deleteValue(key);
    }
  }

  /// Сохранение CSRF токена
  Future<void> saveCsrfToken(String token) async {
    if (_isIsarAvailable) {
      // ✅ ИСПРАВЛЕНО: Сохраняем CSRF токен отдельно, не перезаписываем auth_token!
      await _isarSession.setValue('csrf_token', token);
      AppLogger.d('✅ CSRF token saved to Isar', 'Storage');
    }
  }

  /// Получение CSRF токена
  Future<String?> getCsrfToken() async {
    if (!_isIsarAvailable) return null;
    // ✅ ИСПРАВЛЕНО: Получаем CSRF токен отдельно, не путаем с auth_token!
    return await _isarSession.getValue('csrf_token');
  }

  /// Сохранение зашифрованных учетных данных
  Future<void> saveEncryptedCredentials(String encryptedData) async {
    if (_isIsarAvailable) {
      await _isarSession.setValue('encrypted_credentials', encryptedData);
    }
  }

  /// Получение зашифрованных учетных данных
  Future<String?> getEncryptedCredentials() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getValue('encrypted_credentials');
  }

  /// Сохранение публичного ключа сервера
  Future<void> saveServerPublicKey(String key) async {
    if (_isIsarAvailable) {
      await _isarSession.saveEncryptionKey('server_public_key', key);
    }
  }

  /// Получение публичного ключа сервера
  Future<String?> getServerPublicKey() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getEncryptionKey('server_public_key');
  }

  /// Сохранение device public ID
  Future<void> saveDevicePublicId(String id) async {
    if (!_isIsarAvailable) return;
    // Сохраняем как настройку
    await _isarSession.saveSetting('device_public_id', id);
  }

  /// Получение device public ID
  Future<String?> getDevicePublicId() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getSetting('device_public_id');
  }

  /// Сохранение device secret ID
  Future<void> saveDeviceSecretId(String id) async {
    if (!_isIsarAvailable) return;
    await _isarSession.saveSetting('device_secret_id', id);
  }

  /// Получение device secret ID
  Future<String?> getDeviceSecretId() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getSetting('device_secret_id');
  }

  /// Сохранение информации о пользователе
  Future<void> saveUser(dynamic user) async {
    if (!_isIsarAvailable) return;
    final userJson = user.toJson();
    await _isarSession.saveUserData(
      oderId: userJson['id']?.toString() ?? '',
      uniqueId: userJson['unique_id'],
      displayName: userJson['display_name'] ?? userJson['name'],
      avatarUrl: userJson['avatar_url'],
      profileJson: json.encode(userJson),
    );
  }

  /// Получение информации о пользователе
  Future<String?> getUser() async {
    if (!_isIsarAvailable) return null;
    final user = await _isarSession.getUserData();
    return user?.profileJson;
  }

  /// Сохранение секретного ключа для шифрования аватаров
  Future<void> saveSecretKey(String key) async {
    if (_isIsarAvailable) {
      await _isarSession.saveEncryptionKey('avatar_secret_key', key);
    }
  }

  /// Получение секретного ключа для шифрования аватаров
  Future<String?> getSecretKey() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getEncryptionKey('avatar_secret_key');
  }

  /// Сохранение ключа шифрования
  Future<void> saveEncryptionKey(String key) async {
    if (_isIsarAvailable) {
      await _isarSession.saveEncryptionKey('hive_encryption_key', key);
    }
  }

  /// Получение ключа шифрования
  Future<String?> getEncryptionKey() async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getEncryptionKey('hive_encryption_key');
  }

  /// Сохранение согласованного протокола с пользователем
  Future<void> saveAgreedProtocol(String userId, String protocol) async {
    if (_isIsarAvailable) {
      await _isarSession.saveSetting('agreed_protocol_$userId', protocol);
    }
  }

  /// Получение согласованного протокола с пользователем
  Future<String?> getAgreedProtocol(String userId) async {
    if (!_isIsarAvailable) return null;
    return await _isarSession.getSetting('agreed_protocol_$userId');
  }

  /// Очистка согласованного протокола с пользователем
  Future<void> clearAgreedProtocol(String userId) async {
    if (_isIsarAvailable) {
      await _isarSession.saveSetting('agreed_protocol_$userId', '');
    }
  }
  
  /// Сохранение расшифрованного сообщения
  Future<void> saveDecryptedMessage(String messageId, String decryptedContent) async {
    if (!_isIsarAvailable) {
      AppLogger.w('⚠️ Isar not available, cannot save decrypted message', 'Storage');
      return;
    }
    
    try {
      // Сохраняем расшифрованное сообщение в настройках
      await _isarSession.saveSetting('decrypted_message_$messageId', decryptedContent);
    } catch (e) {
    }
  }
  
  /// Получение расшифрованного сообщения
  Future<String?> getDecryptedMessage(String messageId) async {
    if (!_isIsarAvailable) return null;
    
    try {
      return await _isarSession.getSetting('decrypted_message_$messageId');
    } catch (e) {
      return null;
    }
  }
}