import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../domain/services/storage_service.dart';
import '../utils/logger.dart';

/// ✅ НОВЫЙ: Сервис кэширования данных для быстрого запуска
class DataCacheService {
  static const String _contactsCacheKey = 'cached_contacts';
  static const String _avatarsCacheKey = 'cached_avatars';
  static const String _subscriptionRequestsCacheKey = 'cached_subscription_requests';
  // Зарезервировано для будущего использования
  // static const String _profileCacheKey = 'cached_profile';
  
  static const Duration _cacheExpiry = Duration(hours: 1);
  
  final StorageServiceExtended _storage;
  
  DataCacheService(this._storage);
  
  /// ✅ Кэширование контактов
  Future<void> cacheContacts(List<Map<String, dynamic>> contacts) async {
    try {
      final cacheData = {
        'data': contacts,
        'timestamp': DateTime.now().toIso8601String(),
      };
      await _storage.saveData(_contactsCacheKey, jsonEncode(cacheData));
      AppLogger.d('✅ Contacts cached (${contacts.length} items)', 'DataCache');
    } catch (e) {
      AppLogger.e('Failed to cache contacts', 'DataCache', e);
    }
  }
  
  /// ✅ Получение кэшированных контактов
  Future<List<Map<String, dynamic>>?> getCachedContacts() async {
    try {
      final cached = await _storage.getData(_contactsCacheKey);
      if (cached == null) return null;
      
      final cacheData = jsonDecode(cached);
      final timestamp = DateTime.parse(cacheData['timestamp']);
      
      // Проверяем не устарел ли кэш
      if (DateTime.now().difference(timestamp) > _cacheExpiry) {
        AppLogger.d('Contacts cache expired', 'DataCache');
        return null;
      }
      
      final contacts = List<Map<String, dynamic>>.from(cacheData['data']);
      AppLogger.d('✅ Loaded cached contacts (${contacts.length} items)', 'DataCache');
      return contacts;
    } catch (e) {
      AppLogger.e('Failed to load cached contacts', 'DataCache', e);
      return null;
    }
  }
  
  /// ✅ Кэширование аватаров
  Future<void> cacheAvatars(Map<String, Uint8List> avatars) async {
    try {
      final cacheData = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      // Конвертируем аватары в base64 для хранения
      for (final entry in avatars.entries) {
        cacheData[entry.key] = base64Encode(entry.value);
      }
      
      await _storage.saveData(_avatarsCacheKey, jsonEncode(cacheData));
      AppLogger.d('✅ Avatars cached (${avatars.length} items)', 'DataCache');
    } catch (e) {
      AppLogger.e('Failed to cache avatars', 'DataCache', e);
    }
  }
  
  /// ✅ Получение кэшированных аватаров
  Future<Map<String, Uint8List>?> getCachedAvatars() async {
    try {
      final cached = await _storage.getData(_avatarsCacheKey);
      if (cached == null) return null;
      
      final cacheData = jsonDecode(cached);
      final timestamp = DateTime.parse(cacheData['timestamp']);
      
      // Проверяем не устарел ли кэш
      if (DateTime.now().difference(timestamp) > _cacheExpiry) {
        AppLogger.d('Avatars cache expired', 'DataCache');
        return null;
      }
      
      final avatars = <String, Uint8List>{};
      for (final entry in cacheData.entries) {
        if (entry.key != 'timestamp') {
          avatars[entry.key] = base64Decode(entry.value);
        }
      }
      
      AppLogger.d('✅ Loaded cached avatars (${avatars.length} items)', 'DataCache');
      return avatars;
    } catch (e) {
      AppLogger.e('Failed to load cached avatars', 'DataCache', e);
      return null;
    }
  }
  
  /// ✅ Кэширование запросов на подписку
  Future<void> cacheSubscriptionRequests(List<Map<String, dynamic>> requests) async {
    try {
      final cacheData = {
        'data': requests,
        'timestamp': DateTime.now().toIso8601String(),
      };
      await _storage.saveData(_subscriptionRequestsCacheKey, jsonEncode(cacheData));
      AppLogger.d('✅ Subscription requests cached (${requests.length} items)', 'DataCache');
    } catch (e) {
      AppLogger.e('Failed to cache subscription requests', 'DataCache', e);
    }
  }
  
  /// ✅ Получение кэшированных запросов на подписку
  Future<List<Map<String, dynamic>>?> getCachedSubscriptionRequests() async {
    try {
      final cached = await _storage.getData(_subscriptionRequestsCacheKey);
      if (cached == null) return null;
      
      final cacheData = jsonDecode(cached);
      final timestamp = DateTime.parse(cacheData['timestamp']);
      
      // Проверяем не устарел ли кэш
      if (DateTime.now().difference(timestamp) > _cacheExpiry) {
        AppLogger.d('Subscription requests cache expired', 'DataCache');
        return null;
      }
      
      final requests = List<Map<String, dynamic>>.from(cacheData['data']);
      AppLogger.d('✅ Loaded cached subscription requests (${requests.length} items)', 'DataCache');
      return requests;
    } catch (e) {
      AppLogger.e('Failed to load cached subscription requests', 'DataCache', e);
      return null;
    }
  }
  
  /// ✅ Очистка устаревшего кэша
  Future<void> clearExpiredCache() async {
    try {
      final keys = [_contactsCacheKey, _avatarsCacheKey, _subscriptionRequestsCacheKey];
      
      for (final key in keys) {
        final cached = await _storage.getData(key);
        if (cached != null) {
          try {
            final cacheData = jsonDecode(cached);
            final timestamp = DateTime.parse(cacheData['timestamp']);
            
            if (DateTime.now().difference(timestamp) > _cacheExpiry) {
              await _storage.deleteData(key);
              AppLogger.d('Cleared expired cache: $key', 'DataCache');
            }
          } catch (e) {
            // Если не можем парсить - удаляем
            await _storage.deleteData(key);
            AppLogger.d('Cleared corrupted cache: $key', 'DataCache');
          }
        }
      }
    } catch (e) {
      AppLogger.e('Failed to clear expired cache', 'DataCache', e);
    }
  }
  
  /// ✅ Полная очистка кэша
  Future<void> clearAllCache() async {
    try {
      final keys = [_contactsCacheKey, _avatarsCacheKey, _subscriptionRequestsCacheKey];
      
      for (final key in keys) {
        await _storage.deleteData(key);
      }
      
      AppLogger.i('✅ All cache cleared', 'DataCache');
    } catch (e) {
      AppLogger.e('Failed to clear all cache', 'DataCache', e);
    }
  }
}