import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';
import 'models/profile_models.dart';

/// Сервис для кеширования аватаров с поддержкой обновления
/// Использует SharedPreferences вместо Hive для избежания проблем с инициализацией
class AvatarCacheService {
  static const String _tag = 'AvatarCache';
  static const String _cachePrefix = 'avatar_cache_';
  static const String _cacheKeysKey = 'avatar_cache_keys';
  static const Duration _cacheExpiry = Duration(days: 7);

  SharedPreferences? _prefs;
  bool _initialized = false;
  
  // In-memory cache for faster access
  final Map<String, AvatarData> _memoryCache = {};

  /// Инициализация сервиса
  Future<void> initialize() async {
    if (_initialized) return;
    
    try {
      _prefs = await SharedPreferences.getInstance();
      _initialized = true;
      AppLogger.i('✅ Avatar cache service initialized (SharedPreferences)', _tag);
    } catch (e) {
      AppLogger.e('Failed to initialize avatar cache: $e', _tag);
      // Don't rethrow - allow app to continue without avatar cache
      _initialized = true; // Mark as initialized to prevent retry loops
    }
  }

  /// Получить кешированный аватар
  Future<AvatarData?> getCachedAvatar(String userId) async {
    if (!_initialized) await initialize();
    
    // Check memory cache first
    if (_memoryCache.containsKey(userId)) {
      AppLogger.d('✅ Avatar memory cache hit for $userId', _tag);
      return _memoryCache[userId];
    }
    
    if (_prefs == null) return null;
    
    try {
      final key = _getCacheKey(userId);
      final cached = _prefs!.getString(key);
      
      if (cached == null) {
        AppLogger.d('❌ Avatar cache miss for $userId', _tag);
        return null;
      }

      final data = jsonDecode(cached) as Map<String, dynamic>;
      final cachedAt = DateTime.parse(data['cached_at'] as String);
      
      // Проверяем срок действия кеша
      if (DateTime.now().difference(cachedAt) > _cacheExpiry) {
        AppLogger.d('⏰ Avatar cache expired for $userId', _tag);
        await _prefs!.remove(key);
        _removeFromKeysList(userId);
        return null;
      }

      final avatar = AvatarData.fromJson(data);
      _memoryCache[userId] = avatar; // Store in memory cache
      AppLogger.d('✅ Avatar cache hit for $userId', _tag);
      return avatar;
    } catch (e) {
      AppLogger.w('Error reading avatar cache: $e', _tag);
      return null;
    }
  }

  /// Сохранить аватар в кеш
  Future<void> cacheAvatar(String userId, AvatarData avatar) async {
    if (!_initialized) await initialize();
    if (_prefs == null) return;
    
    try {
      final key = _getCacheKey(userId);
      final data = {
        ...avatar.toJson(),
        'cached_at': DateTime.now().toIso8601String(),
      };
      
      await _prefs!.setString(key, jsonEncode(data));
      _memoryCache[userId] = avatar; // Store in memory cache
      _addToKeysList(userId);
      AppLogger.d('💾 Avatar cached for $userId (${avatar.size} bytes)', _tag);
    } catch (e) {
      AppLogger.w('Error caching avatar: $e', _tag);
    }
  }

  /// Инвалидировать кеш аватара (при обновлении)
  Future<void> invalidateAvatar(String userId) async {
    if (!_initialized) await initialize();
    if (_prefs == null) return;
    
    try {
      final key = _getCacheKey(userId);
      await _prefs!.remove(key);
      _memoryCache.remove(userId);
      _removeFromKeysList(userId);
      AppLogger.d('🔄 Avatar cache invalidated for $userId', _tag);
    } catch (e) {
      AppLogger.w('Error invalidating avatar cache: $e', _tag);
    }
  }

  /// Очистить весь кеш аватаров
  Future<void> clearAll() async {
    if (!_initialized) await initialize();
    if (_prefs == null) return;
    
    try {
      final keys = _getCachedKeys();
      for (final userId in keys) {
        await _prefs!.remove(_getCacheKey(userId));
      }
      await _prefs!.remove(_cacheKeysKey);
      _memoryCache.clear();
      AppLogger.i('🗑️ Avatar cache cleared', _tag);
    } catch (e) {
      AppLogger.w('Error clearing avatar cache: $e', _tag);
    }
  }

  /// Получить статистику кеша
  Future<Map<String, dynamic>> getStats() async {
    if (!_initialized) await initialize();
    if (_prefs == null) {
      return {'error': 'Cache not initialized'};
    }
    
    try {
      final keys = _getCachedKeys();
      int totalSize = 0;
      
      for (final userId in keys) {
        try {
          final cached = _prefs!.getString(_getCacheKey(userId));
          if (cached != null) {
            final data = jsonDecode(cached) as Map<String, dynamic>;
            totalSize += (data['size'] as int?) ?? 0;
          }
        } catch (_) {}
      }

      return {
        'entries': keys.length,
        'total_size_bytes': totalSize,
        'total_size_mb': (totalSize / (1024 * 1024)).toStringAsFixed(2),
      };
    } catch (e) {
      AppLogger.w('Error getting cache stats: $e', _tag);
      return {'error': e.toString()};
    }
  }

  /// Получить ключ кеша для пользователя
  String _getCacheKey(String userId) => '$_cachePrefix$userId';

  /// Проверить, есть ли кешированный аватар
  Future<bool> hasCache(String userId) async {
    if (!_initialized) await initialize();
    if (_memoryCache.containsKey(userId)) return true;
    if (_prefs == null) return false;
    return _prefs!.containsKey(_getCacheKey(userId));
  }

  /// Получить размер кеша в байтах
  Future<int> getCacheSize(String userId) async {
    if (!_initialized) await initialize();
    
    try {
      final cached = await getCachedAvatar(userId);
      return cached?.size ?? 0;
    } catch (e) {
      return 0;
    }
  }
  
  /// Получить список закешированных ключей
  List<String> _getCachedKeys() {
    if (_prefs == null) return [];
    final keysJson = _prefs!.getString(_cacheKeysKey);
    if (keysJson == null) return [];
    try {
      return (jsonDecode(keysJson) as List).cast<String>();
    } catch (_) {
      return [];
    }
  }
  
  /// Добавить userId в список ключей
  void _addToKeysList(String userId) {
    if (_prefs == null) return;
    final keys = _getCachedKeys();
    if (!keys.contains(userId)) {
      keys.add(userId);
      _prefs!.setString(_cacheKeysKey, jsonEncode(keys));
    }
  }
  
  /// Удалить userId из списка ключей
  void _removeFromKeysList(String userId) {
    if (_prefs == null) return;
    final keys = _getCachedKeys();
    if (keys.remove(userId)) {
      _prefs!.setString(_cacheKeysKey, jsonEncode(keys));
    }
  }
  
  /// Получить аватар (base64 строка)
  Future<String?> getAvatar(String userId) async {
    try {
      final avatarData = await getCachedAvatar(userId);
      return avatarData?.content;
    } catch (e) {
      AppLogger.w('Error getting avatar for $userId: $e', _tag);
      return null;
    }
  }
}
