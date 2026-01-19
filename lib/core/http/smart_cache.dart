import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

/// Запись в кэше с TTL
class CacheEntry<T> {
  final T data;
  final DateTime expiresAt;
  final DateTime createdAt;
  final String? etag;

  CacheEntry({
    required this.data,
    required this.expiresAt,
    DateTime? createdAt,
    this.etag,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Проверка истечения срока действия
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Время жизни записи
  Duration get age => DateTime.now().difference(createdAt);

  /// Оставшееся время жизни
  Duration get timeToLive => expiresAt.difference(DateTime.now());

  /// Конвертация в JSON для сохранения
  Map<String, dynamic> toJson() {
    return {
      'data': data,
      'expiresAt': expiresAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'etag': etag,
    };
  }

  /// Создание из JSON
  static CacheEntry<T> fromJson<T>(Map<String, dynamic> json, T Function(dynamic) dataParser) {
    return CacheEntry<T>(
      data: dataParser(json['data']),
      expiresAt: DateTime.parse(json['expiresAt']),
      createdAt: DateTime.parse(json['createdAt']),
      etag: json['etag'],
    );
  }
}

/// Умный кэш с TTL и персистентностью
class SmartCache {
  static final SmartCache _instance = SmartCache._internal();
  factory SmartCache() => _instance;
  SmartCache._internal();

  final Map<String, CacheEntry> _memoryCache = {};
  SharedPreferences? _prefs;
  Timer? _cleanupTimer;

  /// TTL для разных типов данных
  static const Map<String, Duration> defaultTTL = {
    'user_profile': Duration(minutes: 15),
    'public_keys': Duration(minutes: 5),
    'user_status': Duration(seconds: 30),
    'feed_posts': Duration(minutes: 2),
    'contacts': Duration(minutes: 10),
    'chat_messages': Duration(hours: 1),
    'encryption_keys': Duration(minutes: 5),
    'server_config': Duration(hours: 1),
    'app_version': Duration(hours: 6),
  };

  /// Инициализация кэша
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadFromPersistentStorage();
    _startCleanupTimer();
    AppLogger.i('💾 [CACHE] Smart cache initialized with ${_memoryCache.length} entries', 'SmartCache');
  }

  /// Получение данных из кэша с автоматической загрузкой
  Future<T> getCached<T>(
    String key,
    Future<T> Function() fetcher, {
    Duration? customTTL,
    bool forceRefresh = false,
    String? etag,
  }) async {
    // Проверяем принудительное обновление
    if (forceRefresh) {
      AppLogger.d('💾 [CACHE] Force refresh requested for: $key', 'SmartCache');
      return await _fetchAndCache(key, fetcher, customTTL, etag);
    }

    // Проверяем память кэш
    final cached = _memoryCache[key];
    if (cached != null && !cached.isExpired) {
      AppLogger.d('💾 [CACHE] Memory cache hit: $key (TTL: ${cached.timeToLive.inSeconds}s)', 'SmartCache');
      return cached.data as T;
    }

    // Если в памяти нет или истек - загружаем
    AppLogger.d('💾 [CACHE] Cache miss for: $key, fetching...', 'SmartCache');
    return await _fetchAndCache(key, fetcher, customTTL, etag);
  }

  /// Получение данных только из кэша (без загрузки)
  T? getCachedOnly<T>(String key) {
    final cached = _memoryCache[key];
    if (cached != null && !cached.isExpired) {
      return cached.data as T;
    }
    return null;
  }

  /// Сохранение данных в кэш
  void put<T>(String key, T data, {Duration? customTTL, String? etag}) {
    final ttl = customTTL ?? _getTTLForKey(key);
    final entry = CacheEntry<T>(
      data: data,
      expiresAt: DateTime.now().add(ttl),
      etag: etag,
    );

    _memoryCache[key] = entry;
    _saveToPersistentStorage(key, entry);

    AppLogger.d('💾 [CACHE] Cached: $key (TTL: ${ttl.inSeconds}s)', 'SmartCache');
  }

  /// Удаление из кэша
  void remove(String key) {
    _memoryCache.remove(key);
    _prefs?.remove('cache_$key');
    AppLogger.d('💾 [CACHE] Removed: $key', 'SmartCache');
  }

  /// Удаление по паттерну
  void removeByPattern(String pattern) {
    final keysToRemove = _memoryCache.keys
        .where((key) => key.contains(pattern))
        .toList();

    AppLogger.i('💾 [CACHE] Removing ${keysToRemove.length} entries matching pattern: $pattern', 'SmartCache');

    for (final key in keysToRemove) {
      remove(key);
    }
  }

  /// Очистка всего кэша
  void clear() {
    final count = _memoryCache.length;
    _memoryCache.clear();
    
    // Очищаем персистентный кэш
    final keys = _prefs?.getKeys().where((key) => key.startsWith('cache_')).toList() ?? [];
    for (final key in keys) {
      _prefs?.remove(key);
    }

    AppLogger.i('💾 [CACHE] Cleared $count cache entries', 'SmartCache');
  }

  /// Предварительная загрузка данных в кэш
  Future<void> preload<T>(
    String key,
    Future<T> Function() fetcher, {
    Duration? customTTL,
  }) async {
    try {
      await getCached(key, fetcher, customTTL: customTTL);
      AppLogger.d('💾 [CACHE] Preloaded: $key', 'SmartCache');
    } catch (e) {
      AppLogger.w('💾 [CACHE] Preload failed for: $key', 'SmartCache', e);
    }
  }

  /// Пакетная предварительная загрузка
  Future<void> preloadBatch<T>(
    Map<String, Future<T> Function()> fetchers, {
    Duration? customTTL,
  }) async {
    final futures = fetchers.entries.map((entry) => 
      preload(entry.key, entry.value, customTTL: customTTL)
    );

    await Future.wait(futures);
    AppLogger.i('💾 [CACHE] Preloaded batch of ${fetchers.length} items', 'SmartCache');
  }

  /// Загрузка и кэширование данных
  Future<T> _fetchAndCache<T>(
    String key,
    Future<T> Function() fetcher,
    Duration? customTTL,
    String? etag,
  ) async {
    try {
      final data = await fetcher();
      put(key, data, customTTL: customTTL, etag: etag);
      return data;
    } catch (e) {
      AppLogger.w('💾 [CACHE] Fetch failed for: $key', 'SmartCache', e);
      
      // Возвращаем устаревшие данные если есть
      final staleData = _memoryCache[key];
      if (staleData != null) {
        AppLogger.i('💾 [CACHE] Returning stale data for: $key', 'SmartCache');
        return staleData.data as T;
      }
      
      rethrow;
    }
  }

  /// Получение TTL для ключа
  Duration _getTTLForKey(String key) {
    // Ищем подходящий паттерн
    for (final entry in defaultTTL.entries) {
      if (key.contains(entry.key)) {
        return entry.value;
      }
    }
    
    // По умолчанию 5 минут
    return Duration(minutes: 5);
  }

  /// Загрузка из персистентного хранилища
  Future<void> _loadFromPersistentStorage() async {
    if (_prefs == null) return;

    final keys = _prefs!.getKeys().where((key) => key.startsWith('cache_'));
    int loadedCount = 0;

    for (final prefKey in keys) {
      try {
        final jsonString = _prefs!.getString(prefKey);
        if (jsonString != null) {
          final json = jsonDecode(jsonString);
          final entry = CacheEntry.fromJson(json, (data) => data);
          
          if (!entry.isExpired) {
            final cacheKey = prefKey.substring(6); // Убираем префикс 'cache_'
            _memoryCache[cacheKey] = entry;
            loadedCount++;
          } else {
            // Удаляем устаревшие записи
            _prefs!.remove(prefKey);
          }
        }
      } catch (e) {
        AppLogger.w('💾 [CACHE] Failed to load cache entry: $prefKey', 'SmartCache', e);
        _prefs!.remove(prefKey);
      }
    }

    AppLogger.i('💾 [CACHE] Loaded $loadedCount entries from persistent storage', 'SmartCache');
  }

  /// Сохранение в персистентное хранилище
  void _saveToPersistentStorage(String key, CacheEntry entry) {
    if (_prefs == null) return;

    try {
      final jsonString = jsonEncode(entry.toJson());
      _prefs!.setString('cache_$key', jsonString);
    } catch (e) {
      AppLogger.w('💾 [CACHE] Failed to save cache entry: $key', 'SmartCache', e);
    }
  }

  /// Запуск таймера очистки
  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(Duration(minutes: 5), (_) {
      _cleanupExpiredEntries();
    });
  }

  /// Очистка устаревших записей
  void _cleanupExpiredEntries() {
    final expiredKeys = _memoryCache.entries
        .where((entry) => entry.value.isExpired)
        .map((entry) => entry.key)
        .toList();

    if (expiredKeys.isNotEmpty) {
      AppLogger.d('💾 [CACHE] Cleaning up ${expiredKeys.length} expired entries', 'SmartCache');
      
      for (final key in expiredKeys) {
        remove(key);
      }
    }
  }

  /// Получение статистики кэша
  Map<String, dynamic> getStatistics() {
    final entries = _memoryCache.values.toList();
    
    return {
      'total_entries': entries.length,
      'expired_entries': entries.where((e) => e.isExpired).length,
      'memory_usage_kb': _estimateMemoryUsage(),
      'average_age_seconds': entries.isNotEmpty
          ? entries.map((e) => e.age.inSeconds).reduce((a, b) => a + b) / entries.length
          : 0,
      'entries_by_type': _getEntriesByType(),
      'hit_rate_percent': _calculateHitRate(),
    };
  }

  /// Оценка использования памяти
  int _estimateMemoryUsage() {
    try {
      final jsonString = jsonEncode(_memoryCache.map((k, v) => MapEntry(k, v.toJson())));
      return (jsonString.length * 2) ~/ 1024; // Примерная оценка в KB
    } catch (e) {
      return 0;
    }
  }

  /// Группировка записей по типу
  Map<String, int> _getEntriesByType() {
    final typeCount = <String, int>{};
    
    for (final key in _memoryCache.keys) {
      String type = 'other';
      for (final ttlKey in defaultTTL.keys) {
        if (key.contains(ttlKey)) {
          type = ttlKey;
          break;
        }
      }
      typeCount[type] = (typeCount[type] ?? 0) + 1;
    }
    
    return typeCount;
  }

  /// Расчет hit rate (заглушка - нужна реализация счетчиков)
  double _calculateHitRate() {
    // TODO: Реализовать подсчет hit rate
    return 0.0;
  }

  /// Остановка кэша
  void dispose() {
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    AppLogger.i('💾 [CACHE] Smart cache disposed', 'SmartCache');
  }
}