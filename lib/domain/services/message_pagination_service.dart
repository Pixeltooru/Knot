import '../../core/utils/lru_cache.dart';
import '../../core/utils/logger.dart';
import '../../data/models/message_model.dart';
import '../../data/local/isar/isar_message_storage_service.dart';

/// Конфигурация пагинации сообщений
class MessagePaginationConfig {
  /// Количество сообщений на страницу
  static const int pageSize = 50;
  
  /// Максимальное количество чатов в кэше памяти
  static const int maxCachedChats = 5;
  
  /// Максимальное количество сообщений на чат в памяти
  static const int maxMessagesPerChat = 100;
  
  /// TTL кэша сообщений (30 минут)
  static const Duration cacheTtl = Duration(minutes: 30);
}

/// Метаданные страницы сообщений
class MessagePage {
  final List<MessageModel> messages;
  final int pageIndex;
  final bool hasMore;
  final DateTime loadedAt;

  MessagePage({
    required this.messages,
    required this.pageIndex,
    required this.hasMore,
    DateTime? loadedAt,
  }) : loadedAt = loadedAt ?? DateTime.now();

  /// Проверка актуальности страницы
  bool get isStale => DateTime.now().difference(loadedAt) > MessagePaginationConfig.cacheTtl;
}

/// Кэшированные данные чата
class ChatMessagesCache {
  final String chatId;
  final List<MessageModel> messages;
  final Map<int, MessagePage> pages;
  final int totalCount;
  final DateTime lastAccess;
  
  ChatMessagesCache({
    required this.chatId,
    required this.messages,
    required this.pages,
    required this.totalCount,
    DateTime? lastAccess,
  }) : lastAccess = lastAccess ?? DateTime.now();

  ChatMessagesCache copyWith({
    List<MessageModel>? messages,
    Map<int, MessagePage>? pages,
    int? totalCount,
    DateTime? lastAccess,
  }) {
    return ChatMessagesCache(
      chatId: chatId,
      messages: messages ?? this.messages,
      pages: pages ?? this.pages,
      totalCount: totalCount ?? this.totalCount,
      lastAccess: lastAccess ?? DateTime.now(),
    );
  }

  /// Размер в памяти (приблизительно)
  int get estimatedMemoryBytes {
    // Примерно 500 байт на сообщение (текст + метаданные)
    return messages.length * 500;
  }
}

/// Сервис пагинации сообщений с LRU-кэшем
/// Оптимизирует использование памяти, загружая сообщения постранично
class MessagePaginationService {
  static const String _tag = 'MsgPagination';
  
  final IsarMessageStorageService _storage;
  
  /// LRU-кэш для чатов (максимум 5 чатов в памяти)
  late final LruCache<String, ChatMessagesCache> _chatCache;
  
  /// Счётчики непрочитанных сообщений (легковесные, всегда в памяти)
  final Map<String, int> _unreadCounts = {};
  
  /// Последние сообщения для превью (по 1 на чат)
  final Map<String, MessageModel> _lastMessages = {};

  MessagePaginationService(this._storage) {
    _chatCache = LruCache<String, ChatMessagesCache>(
      maxSize: MessagePaginationConfig.maxCachedChats,
      onEvict: _onChatEvicted,
    );
  }

  /// Callback при удалении чата из кэша
  void _onChatEvicted(String chatId, ChatMessagesCache cache) {
    AppLogger.d('📤 Chat evicted from cache: $chatId (${cache.messages.length} messages, ~${cache.estimatedMemoryBytes ~/ 1024}KB)', _tag);
  }

  /// Получить сообщения чата с пагинацией
  Future<List<MessageModel>> getMessages(
    String chatId, {
    int page = 0,
    bool forceRefresh = false,
    bool reverseOrder = false, // ✅ НОВОЕ: поддержка обратной пагинации
  }) async {
    // Проверяем кэш
    var cache = _chatCache.get(chatId);

    if (cache != null && !forceRefresh) {
      // Проверяем есть ли нужная страница
      final existingPage = cache.pages[page];
      if (existingPage != null && !existingPage.isStale) {
        AppLogger.d('📥 Cache hit for $chatId page $page (${existingPage.messages.length} messages)', _tag);
        return cache.messages;
      }
    }

    // Загружаем страницу из storage
    AppLogger.d('📥 Loading page $page for chat $chatId from storage (reverse: $reverseOrder)', _tag);

    final offset = page * MessagePaginationConfig.pageSize;
    final messages = await _storage.getMessagesPaginated(
      chatId,
      limit: MessagePaginationConfig.pageSize,
      offset: offset,
    );

    // ✅ НОВОЕ: Если нужна обратная пагинация, разворачиваем порядок
    final processedMessages = reverseOrder ? messages.reversed.toList() : messages;

    final hasMore = messages.length >= MessagePaginationConfig.pageSize;

    final newPage = MessagePage(
      messages: processedMessages,
      pageIndex: page,
      hasMore: hasMore,
    );

    // Обновляем кэш
    if (cache == null) {
      cache = ChatMessagesCache(
        chatId: chatId,
        messages: processedMessages,
        pages: {page: newPage},
        totalCount: processedMessages.length,
      );
    } else {
      // Объединяем сообщения
      final allMessages = <MessageModel>[];
      final updatedPages = Map<int, MessagePage>.from(cache.pages);
      updatedPages[page] = newPage;

      // Собираем все сообщения из страниц
      final sortedPageIndices = updatedPages.keys.toList()..sort();
      for (final pageIndex in sortedPageIndices) {
        allMessages.addAll(updatedPages[pageIndex]!.messages);
      }

      // ✅ НОВОЕ: Для обратной пагинации сортируем по timestamp desc
      if (reverseOrder) {
        allMessages.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      }

      // Ограничиваем количество сообщений в памяти
      if (allMessages.length > MessagePaginationConfig.maxMessagesPerChat) {
        // Удаляем старые страницы
        while (allMessages.length > MessagePaginationConfig.maxMessagesPerChat && sortedPageIndices.length > 1) {
          final oldestPage = sortedPageIndices.removeAt(0);
          final removedPage = updatedPages.remove(oldestPage);
          if (removedPage != null) {
            allMessages.removeRange(0, removedPage.messages.length);
          }
        }
      }

      cache = cache.copyWith(
        messages: allMessages,
        pages: updatedPages,
        totalCount: allMessages.length,
      );
    }

    _chatCache.put(chatId, cache);

    // Обновляем последнее сообщение
    if (processedMessages.isNotEmpty) {
      _lastMessages[chatId] = processedMessages.last;
    }

    AppLogger.d('✅ Loaded ${processedMessages.length} messages for $chatId (total cached: ${cache.messages.length})', _tag);

    return cache.messages;
  }

  /// Загрузить следующую страницу
  Future<List<MessageModel>> loadMoreMessages(String chatId) async {
    final cache = _chatCache.get(chatId);
    if (cache == null) {
      return getMessages(chatId, page: 0);
    }

    // Находим последнюю загруженную страницу
    final lastPageIndex = cache.pages.keys.isEmpty ? -1 : cache.pages.keys.reduce((a, b) => a > b ? a : b);
    final lastPage = cache.pages[lastPageIndex];

    if (lastPage != null && !lastPage.hasMore) {
      AppLogger.d('📭 No more messages for $chatId', _tag);
      return cache.messages;
    }

    return getMessages(chatId, page: lastPageIndex + 1);
  }

  /// ✅ НОВОЕ: Загрузить более старые сообщения (для пролистывания вверх)
  Future<List<MessageModel>> loadOlderMessages(String chatId) async {
    final cache = _chatCache.get(chatId);
    if (cache == null) {
      return getLatestMessages(chatId);
    }

    // Находим самую старую страницу (наименьший индекс)
    final minPageIndex = cache.pages.keys.isEmpty ? 0 : cache.pages.keys.reduce((a, b) => a < b ? a : b);
    final oldestPage = cache.pages[minPageIndex];

    if (oldestPage != null && !oldestPage.hasMore) {
      AppLogger.d('📭 No older messages for $chatId', _tag);
      return cache.messages;
    }

    // Загружаем страницу с более старыми сообщениями
    final nextPageIndex = minPageIndex - 1;
    if (nextPageIndex < 0) {
      AppLogger.d('📭 Cannot load negative page index for $chatId', _tag);
      return cache.messages;
    }

    AppLogger.d('📥 Loading older messages page $nextPageIndex for $chatId', _tag);

    // Вычисляем offset для старых сообщений
    final pageSize = MessagePaginationConfig.pageSize;
    final offset = nextPageIndex * pageSize;

    final messages = await _storage.getMessagesPaginated(
      chatId,
      limit: pageSize,
      offset: offset,
    );

    if (messages.isEmpty) {
      AppLogger.d('📭 No more older messages for $chatId', _tag);
      return cache.messages;
    }

    // Сортируем по возрастанию для UI
    messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final hasMore = messages.length >= pageSize;

    final newPage = MessagePage(
      messages: messages,
      pageIndex: nextPageIndex,
      hasMore: hasMore,
    );

    // Обновляем кэш - добавляем старые сообщения в начало
    final updatedPages = Map<int, MessagePage>.from(cache.pages);
    updatedPages[nextPageIndex] = newPage;

    // Собираем все сообщения из страниц
    final allMessages = <MessageModel>[];
    final sortedPageIndices = updatedPages.keys.toList()..sort();
    for (final pageIndex in sortedPageIndices) {
      allMessages.addAll(updatedPages[pageIndex]!.messages);
    }

    // Ограничиваем размер кэша
    if (allMessages.length > MessagePaginationConfig.maxMessagesPerChat) {
      // Удаляем самые новые страницы
      while (allMessages.length > MessagePaginationConfig.maxMessagesPerChat && sortedPageIndices.length > 1) {
        final newestPage = sortedPageIndices.removeLast();
        final removedPage = updatedPages.remove(newestPage);
        if (removedPage != null) {
          allMessages.removeRange(allMessages.length - removedPage.messages.length, allMessages.length);
        }
      }
    }

    final updatedCache = cache.copyWith(
      messages: allMessages,
      pages: updatedPages,
      totalCount: allMessages.length,
    );

    _chatCache.put(chatId, updatedCache);

    AppLogger.d('✅ Loaded older ${messages.length} messages for $chatId (total: ${allMessages.length})', _tag);

    return allMessages;
  }

  /// ✅ НОВОЕ: Загрузить последние сообщения (обратная пагинация для запросов)
  Future<List<MessageModel>> getLatestMessages(
    String chatId, {
    int limit = 50,
    bool forceRefresh = false,
  }) async {
    // Проверяем кэш
    var cache = _chatCache.get(chatId);

    if (cache != null && !forceRefresh && cache.messages.isNotEmpty) {
      // Если есть кэшированные сообщения, возвращаем их
      AppLogger.d('📥 Cache hit for latest messages in $chatId (${cache.messages.length} messages)', _tag);
      return cache.messages;
    }

    // Загружаем последние сообщения из storage
    AppLogger.d('📥 Loading latest $limit messages for $chatId from storage', _tag);

    // Получаем общее количество сообщений
    final totalCount = await _storage.getMessageCount(chatId);
    if (totalCount == 0) {
      AppLogger.d('📭 No messages in $chatId', _tag);
      return [];
    }

    // Вычисляем offset для последних сообщений
    final offset = totalCount > limit ? totalCount - limit : 0;
    final actualLimit = totalCount > limit ? limit : totalCount;

    final messages = await _storage.getMessagesPaginated(
      chatId,
      limit: actualLimit,
      offset: offset,
    );

    // ✅ ИСПРАВЛЕНО: Сортируем по возрастанию timestamp для UI (старые → новые)
    messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final hasMore = offset > 0; // Есть ли ещё старые сообщения

    final newPage = MessagePage(
      messages: messages,
      pageIndex: 0,
      hasMore: hasMore,
    );

    // Обновляем кэш
    cache = ChatMessagesCache(
      chatId: chatId,
      messages: messages,
      pages: {0: newPage},
      totalCount: messages.length,
    );

    _chatCache.put(chatId, cache);

    // Обновляем последнее сообщение
    if (messages.isNotEmpty) {
      _lastMessages[chatId] = messages.last; // Последнее сообщение - самое новое
    }

    AppLogger.d('✅ Loaded latest ${messages.length} messages for $chatId (has more: $hasMore)', _tag);

    return messages;
  }

  /// Добавить новое сообщение в кэш
  void addMessage(String chatId, MessageModel message) {
    var cache = _chatCache.get(chatId);
    
    if (cache != null) {
      final updatedMessages = List<MessageModel>.from(cache.messages)..add(message);
      
      // Ограничиваем размер
      if (updatedMessages.length > MessagePaginationConfig.maxMessagesPerChat) {
        updatedMessages.removeAt(0);
      }
      
      cache = cache.copyWith(
        messages: updatedMessages,
        totalCount: updatedMessages.length,
      );
      _chatCache.put(chatId, cache);
    }
    
    // Обновляем последнее сообщение
    _lastMessages[chatId] = message;
    
    // Увеличиваем счётчик непрочитанных
    _unreadCounts[chatId] = (_unreadCounts[chatId] ?? 0) + 1;
  }

  /// Обновить статус сообщения
  void updateMessageStatus(String chatId, String messageId, MessageStatus status) {
    final cache = _chatCache.get(chatId);
    if (cache == null) return;
    
    final index = cache.messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;
    
    final updatedMessages = List<MessageModel>.from(cache.messages);
    updatedMessages[index] = updatedMessages[index].copyWith(status: status);
    
    _chatCache.put(chatId, cache.copyWith(messages: updatedMessages));
  }

  /// Получить последнее сообщение чата (для превью)
  MessageModel? getLastMessage(String chatId) {
    return _lastMessages[chatId];
  }

  /// Получить количество непрочитанных сообщений
  int getUnreadCount(String chatId) {
    return _unreadCounts[chatId] ?? 0;
  }

  /// Сбросить счётчик непрочитанных
  void markAsRead(String chatId) {
    _unreadCounts[chatId] = 0;
  }

  /// Очистить кэш чата
  void clearChat(String chatId) {
    _chatCache.remove(chatId);
    _lastMessages.remove(chatId);
    _unreadCounts.remove(chatId);
  }

  /// Очистить весь кэш
  void clearAll() {
    _chatCache.clear();
    _lastMessages.clear();
    _unreadCounts.clear();
    AppLogger.i('🗑️ All message caches cleared', _tag);
  }

  /// Получить статистику использования памяти
  Map<String, dynamic> getMemoryStats() {
    int totalMessages = 0;
    int totalBytes = 0;
    
    for (final cache in _chatCache.values) {
      totalMessages += cache.messages.length;
      totalBytes += cache.estimatedMemoryBytes;
    }
    
    return {
      'cachedChats': _chatCache.length,
      'maxChats': MessagePaginationConfig.maxCachedChats,
      'totalMessages': totalMessages,
      'estimatedMemoryKB': totalBytes ~/ 1024,
      'lastMessagesCount': _lastMessages.length,
      'unreadChatsCount': _unreadCounts.length,
    };
  }

  /// Предзагрузить сообщения для чата
  Future<void> preloadChat(String chatId) async {
    if (!_chatCache.containsKey(chatId)) {
      await getMessages(chatId, page: 0);
    }
  }

  /// Проверить есть ли чат в кэше
  bool isChatCached(String chatId) {
    return _chatCache.containsKey(chatId);
  }
}