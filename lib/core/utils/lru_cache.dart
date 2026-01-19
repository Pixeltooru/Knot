import 'dart:collection';

/// LRU (Least Recently Used) кэш с ограничением по количеству элементов
/// Используется для оптимизации памяти - хранит только N последних использованных элементов
class LruCache<K, V> {
  final int maxSize;
  final LinkedHashMap<K, V> _cache = LinkedHashMap<K, V>();
  
  /// Callback при удалении элемента из кэша (для очистки ресурсов)
  final void Function(K key, V value)? onEvict;

  LruCache({
    required this.maxSize,
    this.onEvict,
  }) : assert(maxSize > 0, 'maxSize must be positive');

  /// Количество элементов в кэше
  int get length => _cache.length;
  
  /// Размер кэша (алиас для length)
  int get size => _cache.length;

  /// Проверка наличия ключа
  bool containsKey(K key) => _cache.containsKey(key);

  /// Получить значение по ключу (обновляет позицию в LRU)
  V? get(K key) {
    if (!_cache.containsKey(key)) return null;
    
    // Перемещаем в конец (самый недавно использованный)
    final value = _cache.remove(key) as V;
    _cache[key] = value;
    return value;
  }

  /// Добавить или обновить значение
  void put(K key, V value) {
    // Если ключ уже есть - удаляем для обновления позиции
    if (_cache.containsKey(key)) {
      _cache.remove(key);
    }
    
    // Если кэш полон - удаляем самый старый элемент
    while (_cache.length >= maxSize) {
      final oldestKey = _cache.keys.first;
      final oldestValue = _cache.remove(oldestKey) as V;
      onEvict?.call(oldestKey, oldestValue);
    }
    
    _cache[key] = value;
  }

  /// Удалить элемент по ключу
  V? remove(K key) {
    final value = _cache.remove(key);
    if (value != null) {
      onEvict?.call(key, value);
    }
    return value;
  }

  /// Очистить весь кэш
  void clear() {
    if (onEvict != null) {
      for (final entry in _cache.entries) {
        onEvict!(entry.key, entry.value);
      }
    }
    _cache.clear();
  }

  /// Получить все ключи
  Iterable<K> get keys => _cache.keys;

  /// Получить все значения
  Iterable<V> get values => _cache.values;

  /// Получить все записи
  Iterable<MapEntry<K, V>> get entries => _cache.entries;

  /// Обновить значение если существует
  void update(K key, V Function(V value) updater) {
    final value = get(key);
    if (value != null) {
      put(key, updater(value));
    }
  }

  /// Получить или создать значение
  V getOrPut(K key, V Function() ifAbsent) {
    if (_cache.containsKey(key)) {
      // Перемещаем в конец (самый недавно использованный)
      final value = _cache.remove(key) as V;
      _cache[key] = value;
      return value;
    }
    final newValue = ifAbsent();
    put(key, newValue);
    return newValue;
  }

  @override
  String toString() => 'LruCache(size: $length/$maxSize, keys: ${_cache.keys.toList()})';
}

/// LRU кэш с поддержкой TTL (Time To Live)
class LruCacheWithTtl<K, V> extends LruCache<K, V> {
  final Duration ttl;
  final Map<K, DateTime> _timestamps = {};

  LruCacheWithTtl({
    required super.maxSize,
    required this.ttl,
    super.onEvict,
  });

  @override
  V? get(K key) {
    // Проверяем TTL
    final timestamp = _timestamps[key];
    if (timestamp != null && DateTime.now().difference(timestamp) > ttl) {
      remove(key);
      return null;
    }
    return super.get(key);
  }

  @override
  void put(K key, V value) {
    super.put(key, value);
    _timestamps[key] = DateTime.now();
  }

  @override
  V? remove(K key) {
    _timestamps.remove(key);
    return super.remove(key);
  }

  @override
  void clear() {
    _timestamps.clear();
    super.clear();
  }

  /// Удалить все просроченные элементы
  void evictExpired() {
    final now = DateTime.now();
    final expiredKeys = <K>[];
    
    for (final entry in _timestamps.entries) {
      if (now.difference(entry.value) > ttl) {
        expiredKeys.add(entry.key);
      }
    }
    
    for (final key in expiredKeys) {
      remove(key);
    }
  }
}