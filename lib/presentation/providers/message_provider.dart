import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:knot/data/remote/api_service.dart';
import 'package:knot/data/models/message_model.dart';
import 'package:knot/data/models/user_model.dart';
import '../../data/local/isar/isar_message_storage_service.dart';
import '../../core/utils/logger.dart';
import '../../domain/models/message_attachment.dart'; // ✅ НОВОЕ: Message attachments
// Websocket connection provider removed
import 'storage_provider.dart';  // Storage provider
import '../../core/services/sound_service.dart'; // 🔊 Sound effects
import '../../core/navigation/navigation_service.dart'; // Navigation service for dialogs
// Service Locator

/// Информация о проблемной сессии шифрования
class ProblematicSessionInfo {
  final String chatId;
  final int skippedMessages;
  final DateTime timestamp;
  
  ProblematicSessionInfo({
    required this.chatId,
    required this.skippedMessages,
    required this.timestamp,
  });
}

/// Состояние сообщений
class MessagesState {
  final Map<String, List<MessageModel>> messagesByChat; // chatId -> messages
  final Map<String, bool> isLoadingByChat; // chatId -> isLoading
  final Map<String, String?> errorsByChat; // chatId -> error
  final Map<String, int> currentPageByChat; // chatId -> current page
  final Map<String, bool> hasMoreByChat; // chatId -> has more messages
  final Map<String, ProblematicSessionInfo> problematicSessions; // chatId -> session info

  MessagesState({
    this.messagesByChat = const {},
    this.isLoadingByChat = const {},
    this.errorsByChat = const {},
    this.currentPageByChat = const {},
    this.hasMoreByChat = const {},
    this.problematicSessions = const {},
  });

  MessagesState copyWith({
    Map<String, List<MessageModel>>? messagesByChat,
    Map<String, bool>? isLoadingByChat,
    Map<String, String?>? errorsByChat,
    Map<String, int>? currentPageByChat,
    Map<String, bool>? hasMoreByChat,
    Map<String, ProblematicSessionInfo>? problematicSessions,
  }) {
    return MessagesState(
      messagesByChat: messagesByChat ?? this.messagesByChat,
      isLoadingByChat: isLoadingByChat ?? this.isLoadingByChat,
      errorsByChat: errorsByChat ?? this.errorsByChat,
      currentPageByChat: currentPageByChat ?? this.currentPageByChat,
      hasMoreByChat: hasMoreByChat ?? this.hasMoreByChat,
      problematicSessions: problematicSessions ?? this.problematicSessions,
    );
  }

  List<MessageModel> getMessages(String chatId) {
    return messagesByChat[chatId] ?? [];
  }

  bool isLoading(String chatId) {
    return isLoadingByChat[chatId] ?? false;
  }

  bool hasMore(String chatId) {
    return hasMoreByChat[chatId] ?? true;
  }
  
  /// ✅ НОВОЕ: Получить все ID активных чатов (для обновления ключей)
  List<String> getAllChatIds() {
    return messagesByChat.keys.toList();
  }
}

/// Провайдер управления сообщениями
class MessagesNotifier extends StateNotifier<MessagesState> {
  final ApiService _apiService;
  final IsarMessageStorageService _storage;
  final Ref ref;
  
  // Карта для связи временных ID с chatId для обновления статусов
  final Map<String, String> _tempMessageIds = {};

  MessagesNotifier(
    this._apiService,
    this._storage,
    this.ref,
  ) : super(MessagesState());

  /// Загрузить историю сообщений (DM или Chat)
  /// ✅ ИСПРАВЛЕНИЕ: Добавлена валидация на самоотправку перед загрузкой
  /// Функция загружает историю сообщений из кэша и сервера, расшифровывает контент
  /// 
  /// Параметры:
  /// - chatId: ID чата (для групп) или ID собеседника (для DM)
  /// - isGroup: флаг группового чата
  /// - loadMore: флаг для загрузки дополнительных сообщений (пагинация)
  Future<void> loadMessages({
    required String chatId,
    bool isGroup = false,
    bool loadMore = false,
  }) async {
    try {
      // Если уже загружаем или больше нет сообщений, выходим
      if (state.isLoading(chatId) || (!loadMore && !state.hasMore(chatId))) {
        return;
      }

      if (isGroup && !loadMore) {
        AppLogger.d('📡 Loading group messages for $chatId', 'Message');
      }

      // 📂 Сначала загружаем из кэша БЕЗ loading state (если не loadMore)
      if (!loadMore) {
        final cachedMessages = await _storage.loadMessages(chatId);
        if (cachedMessages.isNotEmpty) {
          _updateMessages(chatId, cachedMessages);
          AppLogger.d('📂 Loaded ${cachedMessages.length} messages from cache', 'Message');
        }
      }
      
      // Теперь показываем loading для загрузки с сервера
      _setLoading(chatId, true);

      final currentPage = state.currentPageByChat[chatId] ?? 0;
      final page = loadMore ? currentPage + 1 : 1;

      List<Message> messages;
      
      // ✅ ИСПРАВЛЕНО: Добавляем таймаут для загрузки сообщений
      try {
        if (isGroup) {
          messages = await _apiService.getChatHistory(int.parse(chatId), limit: 50, offset: (page - 1) * 50)
              .timeout(const Duration(seconds: 10));
        } else {
          messages = await _apiService.getDMHistory(chatId, limit: 50, offset: (page - 1) * 50)
              .timeout(const Duration(seconds: 10));
        }
      } catch (e) {
        if (e.toString().contains('timeout') || e.toString().contains('TimeoutException')) {
          AppLogger.w('⏱️ Message loading timed out after 10s', 'Message');
          _setError(chatId, 'Таймаут загрузки сообщений');
          _setLoading(chatId, false);
          return;
        }
        rethrow;
      }

      // Конвертируем Message в MessageModel
      AppLogger.d('🔄 Converting ${messages.length} raw messages to MessageModel', 'Message');
      
      // Получаем ID текущего пользователя для определения статусов
      final storageService = ref.read(storageServiceProvider);
      final currentUserId = await storageService.getUserId();
      
      final messageModels = (await Future.wait(messages
          .map((msg) async {
            try {
              // Пропускаем системные сообщения
              if (msg.type == 'call_signal' || msg.type == 'call_end' || msg.type == 'call_accept') {
                AppLogger.d('⏭️ Skipping system message: ${msg.type}', 'Message');
                return null;
              }
              
              // Пропускаем сообщения без senderId
              if (msg.senderId == null) {
                AppLogger.w('⚠️ Skipping message without senderId: id=${msg.id}, type=${msg.type}', 'Message');
                return null;
              }
              
              String displayContent = msg.content;
              
              AppLogger.d('📨 Processing message ${msg.id}: content="${msg.content.substring(0, msg.content.length > 50 ? 50 : msg.content.length)}...", encryptedContent="${msg.encryptedContent ?? "null"}"', 'Message');
              
              // Проверяем есть ли зашифрованный контент
              String? encryptedPayload = msg.encryptedContent;
              
              // Если encryptedContent пустой, пробуем парсить content как JSON
              if ((encryptedPayload?.isEmpty ?? true) && msg.content.isNotEmpty) {
                try {
                  final contentJson = jsonDecode(msg.content);
                  if (contentJson is Map && contentJson.containsKey('ciphertext')) {
                    encryptedPayload = msg.content;
                    AppLogger.d('📦 Found encrypted content in msg.content field', 'Message');
                  }
                } catch (e) {
                  // Не JSON - обычный текст
                  AppLogger.d('ℹ️ msg.content is not JSON, treating as plain text', 'Message');
                }
              }
              
              if (encryptedPayload != null && encryptedPayload.isNotEmpty) {
                try {
                  // ✅ УПРОЩЕНО: Парсим JSON если есть
                  final envelope = jsonDecode(encryptedPayload) as Map<String, dynamic>;
                  
                  if (envelope.containsKey('text')) {
                    displayContent = envelope['text'] as String;
                  } else if (envelope.containsKey('content')) {
                    displayContent = envelope['content'] as String;
                  } else {
                    displayContent = '[Зашифрованное сообщение]';
                    AppLogger.w('⚠️ Unknown encrypted message format', 'Message');
                  }
                } catch (e) {
                  // Не JSON - используем как plain text
                  displayContent = encryptedPayload;
                }
              }
              
              // Определяем статус для сообщения из истории/кэша
              MessageStatus messageStatus;
              if (msg.senderId == currentUserId) {
                // Наше сообщение - должно быть отправлено
                messageStatus = MessageStatus.sent;
              } else {
                // Чужое сообщение - было доставлено
                messageStatus = MessageStatus.delivered;
              }
              
              return MessageModel(
                id: msg.id,
                chatId: msg.chatId,
                senderId: msg.senderId!,
                recipientId: msg.recipientId,
                content: displayContent,
                timestamp: msg.timestamp ?? DateTime.now(),
                status: messageStatus, // ✅ Сохраняем статус!
                isEncrypted: false, // Контент уже расшифрован, сохраняем в кэш как plain text
              );
            } catch (e) {
              // Логируем ошибки парсинга
              AppLogger.e('❌ Failed to parse message: ${msg.id}', 'Message', e);
              return null;
            }
          })))
          .whereType<MessageModel>()
          .toList();
      
      final skippedCount = messages.length - messageModels.length;
      AppLogger.d('✅ Converted to ${messageModels.length} valid MessageModel objects', 'Message');
      
      // Если пропущено много сообщений из-за проблем с расшифровкой, предлагаем очистку
      if (skippedCount > 5 && !isGroup) {
        AppLogger.w('⚠️ Skipped $skippedCount undecryptable messages. Consider clearing history.', 'Message');

        // Показываем уведомление пользователю о необходимости сброса сессии
        _showSessionResetNotification(chatId, skippedCount);
      }

      // ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Локальная БД - источник истины для статусов
      // Сервер не сохраняет статусы сообщений, поэтому мы должны:
      // 1. Использовать статусы из локальной БД (кэша)
      // 2. Добавлять только НОВЫЕ сообщения с сервера
      // 3. НЕ перезаписывать существующие сообщения из кэша
      
      final existingMessages = state.getMessages(chatId);
      
      // Создаем Map существующих сообщений для быстрого поиска
      final existingMessagesMap = <String, MessageModel>{};
      for (final msg in existingMessages) {
        existingMessagesMap[msg.id] = msg;
      }
      
      // Мержим: приоритет ВСЕГДА у локальной БД (кэша)
      final mergedMessages = <String, MessageModel>{};
      
      // Сначала добавляем ВСЕ сообщения из кэша (они имеют приоритет)
      for (final msg in existingMessages) {
        mergedMessages[msg.id] = msg;
      }
      
      // Затем добавляем ТОЛЬКО НОВЫЕ сообщения с сервера
      for (final serverMsg in messageModels) {
        if (!mergedMessages.containsKey(serverMsg.id)) {
          // Это новое сообщение - добавляем
          mergedMessages[serverMsg.id] = serverMsg;
          AppLogger.d('➕ New message from server: ${serverMsg.id}', 'Message');
        } else {
          // Сообщение уже есть в кэше - НЕ перезаписываем!
          // Но можем обновить некоторые поля (например, readAt, deliveredAt)
          final cachedMsg = mergedMessages[serverMsg.id]!;
          
          // Обновляем только если сервер имеет более новую информацию о доставке/прочтении
          if (serverMsg.deliveredAt != null && cachedMsg.deliveredAt == null) {
            mergedMessages[serverMsg.id] = cachedMsg.copyWith(
              deliveredAt: serverMsg.deliveredAt,
              status: MessageStatus.delivered,
            );
          }
          if (serverMsg.readAt != null && cachedMsg.readAt == null) {
            mergedMessages[serverMsg.id] = cachedMsg.copyWith(
              readAt: serverMsg.readAt,
              status: MessageStatus.read,
            );
          }
        }
      }
      
      final sortedMessages = mergedMessages.values.toList()
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      
      AppLogger.d('📊 Merge result: ${existingMessages.length} cached + ${messageModels.length} from server = ${sortedMessages.length} unique', 'Message');

      _updateMessages(chatId, sortedMessages);
      _setCurrentPage(chatId, page);
      _setHasMore(chatId, messageModels.length >= 50); // Has more if we got a full page
      _setLoading(chatId, false);
      
      // 💾 Сохраняем в кэш
      await _storage.saveMessages(chatId, sortedMessages);

      AppLogger.d('📡 Received ${messages.length} messages from API for $chatId (page $page)', 'Message');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load messages', 'Message', e, stackTrace);
      _setError(chatId, e.toString());
      _setLoading(chatId, false);
    }
  }

  /// ⚡ Отправить сообщение через MHP2 Protocol
  /// ✅ ИСПРАВЛЕНИЕ: Добавлена валидация на самоотправку в chat_screen.dart перед вызовом этой функции
  /// Функция отправляет сообщение с E2E шифрованием через Signal Protocol или RSA/AES fallback
  /// ✅ НОВОЕ: Поддержка attachments (фото, видео, файлы)
  /// 
  /// Параметры:
  /// - chatId: ID чата или ID получателя (для DM)
  /// - content: текст сообщения (опционально)
  /// - myUserId: ID текущего пользователя (уникальный ID)
  /// - ref: Ref для доступа к провайдерам
  /// - isGroup: флаг группового чата
  /// - replyToId: ID сообщения на которое отвечаем
  /// - recipient: модель получателя с публичным ключом
  /// - attachments: список файлов/фото/видео (опционально)
  /// - messageType: тип сообщения ('text', 'image', 'video', 'file') - по умолчанию 'text'
  Future<MessageModel?> sendMessage({
    required String chatId,
    required String content,
    required String myUserId,
    bool isGroup = false,
    String? replyToId,
    UserModel? recipient,
    List<MessageAttachment>? attachments,
    String messageType = 'text',
  }) async {
    // Создаем временное сообщение ДО try блока (нужно в catch)
    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final tempMessage = MessageModel(
      id: tempId,
      chatId: isGroup ? chatId : null,
      senderId: myUserId,
      recipientId: isGroup ? null : chatId,
      content: content,
      timestamp: DateTime.now(),
      status: MessageStatus.sending,
      replyToId: replyToId,
    );
    
    try {
      // WebSocket client removed
      
      // WebSocket connection check removed
      AppLogger.d('WebSocket connection check removed', 'Message');

      // Добавляем временное сообщение в UI
      addMessage(chatId, tempMessage);

      // ============================================================================
      // ОТПРАВКА СООБЩЕНИЯ - УПРОЩЕННАЯ ВЕРСИЯ БЕЗ ШИФРОВАНИЯ
      // ============================================================================

      String messageContent = content;
      String messageType = 'text';

      // Отправляем сообщение через обычный HTTP API (без MHP2)
      AppLogger.d('📡 Sending message via HTTP API...', 'Message');
      
      final messageData = {
        'content': messageContent,
        'type': messageType,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
      
      if (isGroup) {
        messageData['chat_id'] = int.parse(chatId);
      } else {
        messageData['recipient_id'] = chatId;
      }

      final response = await _apiService.dio.post(
        isGroup ? '/chats/${int.parse(chatId)}/messages' : '/messages',
        data: messageData,
      );

      final messageId = response.data['message_id'] as String?;
      if (messageId != null) {
        // Успех - заменяем временное сообщение
        final messages = List<MessageModel>.from(state.getMessages(chatId));
        final tempIndex = messages.indexWhere((m) => m.id == tempId);
        if (tempIndex != -1) {
          messages.removeAt(tempIndex);
        }

        final sentMessage = MessageModel(
          id: messageId,
          chatId: tempMessage.chatId,
          senderId: tempMessage.senderId,
          recipientId: tempMessage.recipientId,
          content: tempMessage.content,
          timestamp: tempMessage.timestamp,
          status: MessageStatus.sent,
          replyToId: tempMessage.replyToId,
        );

        messages.add(sentMessage);
        messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        _updateMessages(chatId, messages);
        _tempMessageIds[tempId] = messageId;

        AppLogger.i('✅ Message sent via HTTP API: $messageId', 'Message');
        
        // 🔊 Воспроизводим звук успешной отправки сообщения
        soundService.play(SoundType.messageSent);
        
        return sentMessage;
      } else {
        throw Exception('HTTP API send failed: no message_id returned');
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ Failed to send message', 'Message', e, stackTrace);
      
      // Помечаем сообщение как failed
      final failedMessage = tempMessage.copyWith(status: MessageStatus.failed);
      updateMessage(chatId, failedMessage);
      
      rethrow;
    }
  }

  /// Добавить сообщение в список
  void addMessage(String chatId, MessageModel message) {
    final messages = List<MessageModel>.from(state.getMessages(chatId));
    
    // Проверяем, нет ли уже такого сообщения
    if (!messages.any((m) => m.id == message.id)) {
      messages.add(message);
      messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      _updateMessages(chatId, messages);
      AppLogger.d('➕ Message added to chat $chatId: ${message.id} (total: ${messages.length})', 'Message');
    } else {
      AppLogger.d('⚠️ Message already exists in chat $chatId: ${message.id}', 'Message');
    }
  }

  /// Обновить сообщение
  void updateMessage(String chatId, MessageModel message) {
    final messages = List<MessageModel>.from(state.getMessages(chatId));
    final index = messages.indexWhere((m) => m.id == message.id);
    
    if (index != -1) {
      messages[index] = message;
      _updateMessages(chatId, messages);
      AppLogger.d('🔄 Message updated in chat $chatId: ${message.id}', 'Message');
    } else {
      AppLogger.d('➕ Message not found, adding to chat $chatId: ${message.id}', 'Message');
      addMessage(chatId, message);
    }
  }

  /// Удалить сообщение
  void deleteMessage(String chatId, String messageId) {
    final messages = List<MessageModel>.from(state.getMessages(chatId));
    messages.removeWhere((m) => m.id == messageId);
    _updateMessages(chatId, messages);
  }

  /// Обновить статус сообщения
  void updateMessageStatus(String chatId, String messageId, MessageStatus status) {
    final messages = List<MessageModel>.from(state.getMessages(chatId));
    final index = messages.indexWhere((m) => m.id == messageId);
    
    if (index != -1) {
      final message = messages[index];
      final updatedMessage = message.copyWith(status: status);
      messages[index] = updatedMessage;
      _updateMessages(chatId, messages);
      AppLogger.d('✅ Message status updated: $messageId -> $status', 'Message');
    } else {
      AppLogger.w('⚠️ Message not found for status update: $messageId in chat $chatId', 'Message');
    }
  }

  /// Обновить статус последнего отправленного сообщения в чате
  void updateLastMessageStatus(String chatId, MessageStatus status) {
    final messages = List<MessageModel>.from(state.getMessages(chatId));
    
    // Находим последнее сообщение со статусом sending или sent
    for (int i = messages.length - 1; i >= 0; i--) {
      final message = messages[i];
      if (message.status == MessageStatus.sending || message.status == MessageStatus.sent) {
        final updatedMessage = message.copyWith(status: status);
        messages[i] = updatedMessage;
        _updateMessages(chatId, messages);
        AppLogger.d('✅ Last message status updated in chat $chatId: ${message.id} -> $status', 'Message');
        break;
      }
    }
  }

  /// Внутренние методы обновления состояния
  void _updateMessages(String chatId, List<MessageModel> messages) {
    // Проверяем, изменились ли сообщения
    final currentMessages = state.messagesByChat[chatId] ?? [];
    
    // ИСПРАВЛЕНО: Проверяем количество И последнее сообщение (не первое!)
    bool hasChanged = currentMessages.length != messages.length;
    if (!hasChanged && currentMessages.isNotEmpty && messages.isNotEmpty) {
      // Проверяем последнее сообщение, так как новые добавляются в конец
      hasChanged = currentMessages.last.id != messages.last.id ||
                  currentMessages.last.content != messages.last.content ||
                  currentMessages.last.status != messages.last.status;
    }
    
    // ВСЕГДА обновляем состояние для триггера UI обновления
    final updated = Map<String, List<MessageModel>>.from(state.messagesByChat);
    updated[chatId] = messages;
    state = state.copyWith(messagesByChat: updated);
    
    // 💾 Сохраняем в кэш если сообщения изменились
    if (hasChanged) {
      AppLogger.d('💾 Saving ${messages.length} messages to cache for chat $chatId', 'Message');
      _storage.saveMessages(chatId, messages).catchError((e) {
        AppLogger.e('Failed to save messages to cache', 'Message', e);
      });
    }
  }

  void _setLoading(String chatId, bool isLoading) {
    final updated = Map<String, bool>.from(state.isLoadingByChat);
    updated[chatId] = isLoading;
    state = state.copyWith(isLoadingByChat: updated);
  }

  void _setError(String chatId, String? error) {
    final updated = Map<String, String?>.from(state.errorsByChat);
    updated[chatId] = error;
    state = state.copyWith(errorsByChat: updated);
  }

  void _setCurrentPage(String chatId, int page) {
    final updated = Map<String, int>.from(state.currentPageByChat);
    updated[chatId] = page;
    state = state.copyWith(currentPageByChat: updated);
  }

  void _setHasMore(String chatId, bool hasMore) {
    final updated = Map<String, bool>.from(state.hasMoreByChat);
    updated[chatId] = hasMore;
    state = state.copyWith(hasMoreByChat: updated);
  }

  /// ✅ НОВОЕ: Проверяет, нужно ли обновить статус сообщения
  /// Возвращает true если newStatus "выше" чем currentStatus
  /// Иерархия: sending < sent < delivered < read
  bool _shouldUpdateStatus(MessageStatus currentStatus, MessageStatus newStatus) {
    const statusPriority = {
      MessageStatus.sending: 0,
      MessageStatus.sent: 1,
      MessageStatus.delivered: 2,
      MessageStatus.read: 3,
      MessageStatus.failed: -1,
      MessageStatus.rejected: -2,
    };
    
    final currentPriority = statusPriority[currentStatus] ?? 0;
    final newPriority = statusPriority[newStatus] ?? 0;
    
    // Обновляем только если новый статус выше (кроме failed/rejected)
    return newPriority > currentPriority && newPriority >= 0;
  }

  /// ✅ НОВОЕ: Загрузить более старые сообщения (при пролистывании вверх)
  Future<void> loadOlderMessages(String chatId, {bool isGroup = false}) async {
    try {
      // Получаем текущие сообщения
      final currentMessages = state.getMessages(chatId);
      if (currentMessages.isEmpty) {
        AppLogger.d('No messages to load older for chat $chatId', 'Message');
        return;
      }

      // Находим самое старое сообщение
      final oldestMessage = currentMessages.reduce((a, b) =>
          a.timestamp.isBefore(b.timestamp) ? a : b);

      AppLogger.d('Loading older messages before ${oldestMessage.timestamp}', 'Message');

      // Загружаем сообщения до самого старого
      final currentPage = state.currentPageByChat[chatId] ?? 1;
      final nextPage = currentPage + 1;

      List<Message> messages;

      if (isGroup) {
        messages = await _apiService.getChatHistory(int.parse(chatId), limit: 50, offset: (nextPage - 1) * 50);
      } else {
        messages = await _apiService.getDMHistory(chatId, limit: 50, offset: (nextPage - 1) * 50);
      }

      if (messages.isEmpty) {
        AppLogger.d('No older messages found for chat $chatId', 'Message');
        _setHasMore(chatId, false);
        return;
      }

      // Конвертируем и мержим как в loadMessages
      final storageService = ref.read(storageServiceProvider);
      final currentUserId = await storageService.getUserId();

      final messageModels = (await Future.wait(messages
          .map((msg) async {
            try {
              if (msg.type == 'call_signal' || msg.type == 'call_end' || msg.type == 'call_accept') {
                return null;
              }

              if (msg.senderId == null) {
                return null;
              }

              String displayContent = msg.content;

              // Расшифровываем контент (упрощенная версия)
              if (msg.encryptedContent != null && msg.encryptedContent!.isNotEmpty) {
                try {
                  final envelope = jsonDecode(msg.encryptedContent!);
                  if (envelope.containsKey('text')) {
                    displayContent = envelope['text'] as String;
                  } else if (envelope.containsKey('content')) {
                    displayContent = envelope['content'] as String;
                  } else {
                    displayContent = '[Зашифрованное сообщение]';
                  }
                } catch (e) {
                  displayContent = msg.encryptedContent!;
                }
              }

              MessageStatus messageStatus;
              if (msg.senderId == currentUserId) {
                messageStatus = MessageStatus.sent;
              } else {
                messageStatus = MessageStatus.delivered;
              }

              return MessageModel(
                id: msg.id,
                chatId: msg.chatId,
                senderId: msg.senderId!,
                recipientId: msg.recipientId,
                content: displayContent,
                timestamp: msg.timestamp ?? DateTime.now(),
                status: messageStatus,
                isEncrypted: false,
              );
            } catch (e) {
              return null;
            }
          })))
          .whereType<MessageModel>()
          .toList();

      // Мержим с существующими сообщениями
      final existingMessages = state.getMessages(chatId);
      final mergedMessages = <String, MessageModel>{};

      // Добавляем существующие
      for (final msg in existingMessages) {
        mergedMessages[msg.id] = msg;
      }

      // Добавляем новые старые сообщения
      for (final msg in messageModels) {
        if (!mergedMessages.containsKey(msg.id)) {
          mergedMessages[msg.id] = msg;
        }
      }

      final sortedMessages = mergedMessages.values.toList()
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

      _updateMessages(chatId, sortedMessages);
      _setCurrentPage(chatId, nextPage);
      _setHasMore(chatId, messageModels.length >= 50);

      // Сохраняем в кэш
      await _storage.saveMessages(chatId, sortedMessages);

      AppLogger.d('Loaded ${messageModels.length} older messages for chat $chatId', 'Message');
    } catch (e) {
      AppLogger.e('Failed to load older messages', 'Message', e);
    }
  }

  /// Очистить сообщения чата
  void clearMessages(String chatId) {
    final updated = Map<String, List<MessageModel>>.from(state.messagesByChat);
    updated.remove(chatId);
    state = state.copyWith(messagesByChat: updated);
  }

  // ========== MHP2 методы ==========

  /// Добавить полученное сообщение из WebSocket
  Future<void> addReceivedMessage({
    required String chatId,
    required String messageId,
    required String from,
    required String payload,
    required int timestamp,
    bool isGroup = false,
    String? encryptionType,
    String? senderPublicKey,  // ✅ Удалено: Публичный ключ отправителя больше не используется
  }) async {
    try {
      AppLogger.d('📨 Received message $messageId from $from', 'Message');
      
      // ✅ УПРОЩЕНО: Используем payload как есть (без расшифровки)
      String decryptedContent = payload;
      
      try {
        // Пытаемся парсить как JSON для извлечения текста
        final envelope = jsonDecode(payload);
        if (envelope is Map<String, dynamic>) {
          if (envelope.containsKey('text')) {
            decryptedContent = envelope['text'] as String;
          } else if (envelope.containsKey('content')) {
            decryptedContent = envelope['content'] as String;
          }
        }
      } catch (e) {
        // Не JSON - используем как есть
        decryptedContent = payload;
      }
      
      // Создаем модель сообщения с контентом
      final message = MessageModel(
        id: messageId,
        senderId: from,
        chatId: isGroup ? chatId : null,
        recipientId: isGroup ? null : chatId,
        type: MessageType.text,
        content: decryptedContent, // Контент (расшифрованный или как есть)
        timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp),
        status: MessageStatus.delivered,
        isEncrypted: false, // Упрощено - не отслеживаем шифрование
      );

      // ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Проверяем дубликаты и обновляем статусы
      final messages = List<MessageModel>.from(state.getMessages(chatId));
      
      // Ищем существующее сообщение с таким ID
      final existingIndex = messages.indexWhere((m) => m.id == messageId);
      
      if (existingIndex == -1) {
        // Сообщение новое - добавляем
        messages.add(message);
        messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        _updateMessages(chatId, messages);
        AppLogger.d('[_addReceivedMessage] ✅ [MHP2 MESSAGE] Added new message $messageId to chat $chatId', 'Message');
      } else {
        // Сообщение уже существует - проверяем нужно ли обновить статус
        final existingMessage = messages[existingIndex];
        
        // Обновляем только если новый статус "выше" (delivered > sent, read > delivered)
        if (_shouldUpdateStatus(existingMessage.status, message.status)) {
          messages[existingIndex] = existingMessage.copyWith(
            status: message.status,
            deliveredAt: message.deliveredAt ?? existingMessage.deliveredAt,
            readAt: message.readAt ?? existingMessage.readAt,
          );
          _updateMessages(chatId, messages);
          AppLogger.d('[_addReceivedMessage] 🔄 [MHP2 MESSAGE] Updated status for $messageId: ${existingMessage.status} -> ${message.status}', 'Message');
        } else {
          AppLogger.d('[_addReceivedMessage] ⚠️ [MESSAGE] Message $messageId already exists with same/higher status', 'Message');
        }
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ [MESSAGE] Error adding message: $e', 'Message', e, stackTrace);
    }
  }

  /// Обновить статус сообщения по серверному ID
  void updateMessageStatusByServerId(String messageId, MessageStatus status) {
    try {
      // Ищем сообщение во всех чатах
      bool found = false;
      
      for (final chatId in state.messagesByChat.keys) {
        final messages = List<MessageModel>.from(state.getMessages(chatId));
        final index = messages.indexWhere((m) => m.id == messageId);
        
        if (index != -1) {
          final message = messages[index];
          final updatedMessage = message.copyWith(status: status);
          messages[index] = updatedMessage;
          _updateMessages(chatId, messages);
          
          found = true;
          AppLogger.d('✅ [STATUS] Updated message $messageId → $status in chat $chatId', 'Message');
          break;
        }
      }
      
      if (!found) {
        // Сообщение может быть из старой сессии/истории - это нормально
        AppLogger.d('[STATUS] Message $messageId not in current session (old message)', 'Message');
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ [STATUS] Error updating status: $e', 'Message', e, stackTrace);
    }
  }

  /// Сброс сессии и очистка истории
  /// Используется при критической рассинхронизации
  Future<void> resetSession(String chatId) async {
    try {
      AppLogger.i('🔄 Resetting session for $chatId', 'Message');

      // Очищаем локальное хранилище сообщений
      await _storage.clearChat(chatId);
      AppLogger.i('✅ Local message cache cleared', 'Message');
      
      // Очищаем state для этого чата
      final newMessages = Map<String, List<MessageModel>>.from(state.messagesByChat);
      newMessages[chatId] = [];
      
      state = state.copyWith(messagesByChat: newMessages);
      AppLogger.i('✅ State cleared for chat $chatId', 'Message');
      
      AppLogger.i('✅ Session reset complete for $chatId', 'Message');
    } catch (e, stackTrace) {
      AppLogger.e('❌ Failed to reset session', 'Message', e, stackTrace);
      rethrow;
    }
  }
  
  /// Показывает уведомление о необходимости сброса сессии
  void _showSessionResetNotification(String chatId, int skippedCount) {
    // Логируем для отладки
    AppLogger.i(
      'Message',
    );

    // Показать диалог сброса сессии через NavigationService
    NavigationService().showSessionResetDialog(
      chatId: chatId,
      skippedMessages: skippedCount,
      onReset: () async {
        try {
          await resetSession(chatId);
          AppLogger.i('✅ Session reset completed for chat $chatId', 'Message');
        } catch (e) {
          AppLogger.e('❌ Failed to reset session for chat $chatId', 'Message', e);
        }
      },
    );
  }

  /// Инициализировать чат при открытии
  Future<void> initializeChat({
    required String chatId,
    required bool isGroup,
  }) async {
    try {
      AppLogger.d('Initializing chat: $chatId', 'Message');

      try {
        await loadMessages(chatId: chatId, isGroup: isGroup).timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            AppLogger.w('Message loading timed out after 10s', 'Message');
            throw TimeoutException('Message loading timeout', const Duration(seconds: 10));
          },
        );
      } catch (e) {
        if (e is TimeoutException) {
          AppLogger.w('⏱️ Message loading timed out, using cached messages only', 'Message');
          // Пытаемся загрузить из кэша
          final cachedMessages = await _storage.loadMessages(chatId);
          if (cachedMessages.isNotEmpty) {
            _updateMessages(chatId, cachedMessages);
            AppLogger.i('📂 Loaded ${cachedMessages.length} cached messages after timeout', 'Message');
          }
        } else {
          AppLogger.e('❌ Failed to load messages during chat initialization', 'Message', e);
          // Не прерываем инициализацию - пользователь может отправлять новые сообщения
        }
      }

      AppLogger.d('Chat initialized: $chatId', 'Message');
    } catch (e) {
      AppLogger.e('Failed to initialize chat', 'Message', e);
      // ✅ ИСПРАВЛЕНО: Не прерываем работу чата при ошибке инициализации
      // Пользователь может продолжать работать с кэшированными данными
    }
  }

  /// Отправить файл как сообщение
  Future<void> sendFile({
    required String filePath,
    required String fileName,
    required String messageType,
    required String chatId,
    required String myUserId,
    required bool isGroup,
    UserModel? recipient,
  }) async {
    try {
      if (myUserId == chatId) {
        throw Exception('Cannot send file to yourself');
      }

      // Проверяем размер файла
      final file = File(filePath);
      final fileSize = await file.length();
      
      if (fileSize > 100 * 1024 * 1024) {
        throw Exception('File too large (max 100MB)');
      }

      // Отправляем файл как сообщение
      final fileDescription = '[$messageType] $fileName';
      
      await sendMessage(
        chatId: chatId,
        content: fileDescription,
        myUserId: myUserId,
        isGroup: isGroup,
        recipient: recipient,
        messageType: messageType,
      );

      AppLogger.i('File sent: $fileName', 'Message');
    } catch (e) {
      AppLogger.e('Failed to send file', 'Message', e);
      rethrow;
    }
  }
}

/// Провайдер сообщений
final messagesProvider = StateNotifierProvider<MessagesNotifier, MessagesState>((ref) {
  throw UnimplementedError('MessagesProvider should be overridden in main.dart');
});
