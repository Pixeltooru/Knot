import 'package:isar/isar.dart';
import '../../models/message_model.dart';
import '../../../core/utils/logger.dart';
// Для MessageStatus
import 'isar_service.dart';
import 'message_entity.dart';

/// Сервис для локального хранения сообщений на базе Isar
/// Заменяет Hive-based MessageStorageService для более надежного хранения
class IsarMessageStorageService {
  final IsarService _isarService = IsarService.instance;
  
  /// Получить Isar instance
  Isar? get _isar => _isarService.isar;
  
  /// Инициализация хранилища
  Future<void> init() async {
    try {
      if (!_isarService.isInitialized) {
        await _isarService.initialize();
      }
      AppLogger.i('✅ IsarMessageStorageService initialized', 'IsarMessageStorage');
    } catch (e, stackTrace) {
      AppLogger.e('❌ Failed to initialize IsarMessageStorageService', 'IsarMessageStorage', e, stackTrace);
      rethrow;
    }
  }

  /// Сохранить сообщения для чата
  Future<void> saveMessages(String chatId, List<MessageModel> messages, {
    Map<String, String>? encryptionKeys,
    Map<String, String>? mhp2Ids,
  }) async {
    try {
      if (_isar == null) {
        await init();
      }

      final entities = messages.map((msg) {
        final entity = MessageEntity.fromModel(
          msg,
          encryptedContent: msg.isEncrypted ? msg.content : null, // Сохраняем зашифрованный контент если сообщение зашифровано
          secretKey: encryptionKeys?[msg.id], // Ключ шифрования для этого сообщения
          mhp2Id: mhp2Ids?[msg.id], // ID MHP2 для этого сообщения
          messageOrder: messages.indexOf(msg), // Порядок в списке
        );
        entity.chatId = chatId;
        return entity;
      }).toList();

      await _isar!.writeTxn(() async {
        await _isar!.messageEntitys.putAll(entities);
      });

      AppLogger.d('💾 Saved ${messages.length} messages for chat $chatId', 'IsarMessageStorage');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to save messages for chat $chatId', 'IsarMessageStorage', e, stackTrace);
    }
  }

  /// Загрузить сообщения для чата
  Future<List<MessageModel>> loadMessages(String chatId) async {
    try {
      if (_isar == null) {
        await init();
      }

      final entities = await _isar!.messageEntitys
          .filter()
          .chatIdEqualTo(chatId)
          .sortByTimestamp()
          .findAll();
      
      final messages = entities.map((e) => e.toModel()).toList();

      AppLogger.d('📂 Loaded ${messages.length} cached messages for chat $chatId', 'IsarMessageStorage');
      return messages;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load messages for chat $chatId', 'IsarMessageStorage', e, stackTrace);
      return [];
    }
  }

  /// Добавить одно сообщение в кэш
  Future<void> addMessage(String chatId, MessageModel message, {
    String? encryptedContent,
    String? secretKey,
    String? mhp2Id,
    int? messageOrder,
  }) async {
    try {
      if (_isar == null) {
        await init();
      }

      final entity = MessageEntity.fromModel(
        message,
        encryptedContent: encryptedContent,
        secretKey: secretKey,
        mhp2Id: mhp2Id,
        messageOrder: messageOrder,
      );
      entity.chatId = chatId;

      await _isar!.writeTxn(() async {
        await _isar!.messageEntitys.put(entity);
      });

      AppLogger.d('💾 Added message ${message.id} to chat $chatId', 'IsarMessageStorage');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to add message to cache', 'IsarMessageStorage', e, stackTrace);
    }
  }

  /// Обновить сообщение в кэше
  Future<void> updateMessage(String chatId, MessageModel message, {
    String? encryptedContent,
    String? secretKey,
    String? mhp2Id,
  }) async {
    try {
      if (_isar == null) {
        await init();
      }

      // Находим существующее сообщение
      final existing = await _isar!.messageEntitys
          .filter()
          .messageIdEqualTo(message.id)
          .findFirst();

      if (existing != null) {
        final entity = MessageEntity.fromModel(
          message,
          encryptedContent: encryptedContent ?? existing.encryptedContent,
          secretKey: secretKey ?? existing.secretKey,
          mhp2Id: mhp2Id ?? existing.mhp2Id,
          messageOrder: existing.messageOrder, // Сохраняем существующий порядок
        );
        entity.id = existing.id; // Сохраняем Isar ID
        entity.chatId = chatId;

        await _isar!.writeTxn(() async {
          await _isar!.messageEntitys.put(entity);
        });

        AppLogger.d('📝 Updated message ${message.id}', 'IsarMessageStorage');
      } else {
        // Если не найдено, добавляем
        await addMessage(chatId, message,
          encryptedContent: encryptedContent,
          secretKey: secretKey,
          mhp2Id: mhp2Id,
        );
      }
    } catch (e, stackTrace) {
      AppLogger.e('Failed to update message in cache', 'IsarMessageStorage', e, stackTrace);
    }
  }

  /// Удалить сообщение из кэша
  Future<void> deleteMessage(String chatId, String messageId) async {
    try {
      if (_isar == null) {
        await init();
      }

      await _isar!.writeTxn(() async {
        await _isar!.messageEntitys
            .filter()
            .messageIdEqualTo(messageId)
            .deleteAll();
      });
      
      AppLogger.d('🗑️ Deleted message $messageId', 'IsarMessageStorage');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to delete message from cache', 'IsarMessageStorage', e, stackTrace);
    }
  }

  /// Очистить кэш чата
  Future<void> clearChat(String chatId) async {
    try {
      if (_isar == null) {
        await init();
      }
      
      await _isar!.writeTxn(() async {
        await _isar!.messageEntitys
            .filter()
            .chatIdEqualTo(chatId)
            .deleteAll();
      });
      
      AppLogger.d('🗑️ Cleared cache for chat $chatId', 'IsarMessageStorage');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to clear chat cache', 'IsarMessageStorage', e, stackTrace);
    }
  }

  /// Очистить весь кэш сообщений
  Future<void> clearAll() async {
    try {
      if (_isar == null) {
        await init();
      }
      
      await _isar!.writeTxn(() async {
        await _isar!.messageEntitys.clear();
      });
      
      AppLogger.d('🗑️ Cleared all message cache', 'IsarMessageStorage');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to clear all message cache', 'IsarMessageStorage', e, stackTrace);
    }
  }

  /// Получить время последнего обновления кэша
  Future<DateTime?> getLastUpdate(String chatId) async {
    try {
      if (_isar == null) {
        await init();
      }

      final lastMessage = await _isar!.messageEntitys
          .filter()
          .chatIdEqualTo(chatId)
          .sortByUpdatedAtDesc()
          .findFirst();
      
      return lastMessage?.updatedAt;
    } catch (e) {
      return null;
    }
  }

  /// Загрузить сообщения с пагинацией
  Future<List<MessageModel>> getMessagesPaginated(
    String chatId, {
    required int limit,
    required int offset,
  }) async {
    try {
      if (_isar == null) {
        await init();
      }

      final entities = await _isar!.messageEntitys
          .filter()
          .chatIdEqualTo(chatId)
          .sortByTimestamp()
          .offset(offset)
          .limit(limit)
          .findAll();
      
      final messages = entities.map((e) => e.toModel()).toList();

      AppLogger.d('📄 Loaded page (offset: $offset, limit: $limit) - ${messages.length} messages for chat $chatId', 'IsarMessageStorage');
      return messages;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load paginated messages for chat $chatId', 'IsarMessageStorage', e, stackTrace);
      return [];
    }
  }

  /// Получить общее количество сообщений в чате
  Future<int> getMessageCount(String chatId) async {
    try {
      if (_isar == null) {
        await init();
      }

      return await _isar!.messageEntitys
          .filter()
          .chatIdEqualTo(chatId)
          .count();
    } catch (e) {
      AppLogger.e('Failed to get message count for chat $chatId', 'IsarMessageStorage', e);
      return 0;
    }
  }

  /// Получить список всех chatId в хранилище
  Future<List<String>> getAllChatIds() async {
    try {
      if (_isar == null) {
        await init();
      }

      final entities = await _isar!.messageEntitys
          .where()
          .distinctByChatId()
          .findAll();
      
      final chatIds = entities.map((e) => e.chatId).toSet().toList();
      AppLogger.d('📋 Found ${chatIds.length} chats in storage', 'IsarMessageStorage');
      return chatIds;
    } catch (e) {
      AppLogger.e('Failed to get all chat IDs', 'IsarMessageStorage', e);
      return [];
    }
  }

  /// Найти сообщение по ID
  Future<MessageModel?> findMessageById(String messageId) async {
    try {
      if (_isar == null) {
        await init();
      }

      final entity = await _isar!.messageEntitys
          .filter()
          .messageIdEqualTo(messageId)
          .findFirst();
      
      return entity?.toModel();
    } catch (e) {
      AppLogger.e('Failed to find message by ID: $messageId', 'IsarMessageStorage', e);
      return null;
    }
  }

  /// Поиск сообщений по тексту
  Future<List<MessageModel>> searchMessages(
    String query, {
    String? chatId,
    int? limit,
  }) async {
    try {
      if (_isar == null) {
        await init();
      }

      var filter = _isar!.messageEntitys
          .filter()
          .contentContains(query, caseSensitive: false);
      
      if (chatId != null) {
        filter = filter.chatIdEqualTo(chatId);
      }
      
      var queryBuilder = filter.sortByTimestampDesc();
      
      if (limit != null) {
        queryBuilder = queryBuilder.limit(limit) as QueryBuilder<MessageEntity, MessageEntity, QAfterSortBy>;
      }
      
      final entities = await queryBuilder.findAll();
      return entities.map((e) => e.toModel()).toList();
    } catch (e) {
      AppLogger.e('Failed to search messages', 'IsarMessageStorage', e);
      return [];
    }
  }

  /// Поиск сообщений по предикату во всех чатах
  Future<List<MessageModel>> searchAllMessages(
    bool Function(MessageModel) predicate, {
    int? limit,
  }) async {
    try {
      final chatIds = await getAllChatIds();
      final results = <MessageModel>[];
      
      for (final chatId in chatIds) {
        final messages = await loadMessages(chatId);
        for (final msg in messages) {
          if (predicate(msg)) {
            results.add(msg);
            if (limit != null && results.length >= limit) {
              return results;
            }
          }
        }
      }
      
      return results;
    } catch (e) {
      AppLogger.e('Failed to search all messages', 'IsarMessageStorage', e);
      return [];
    }
  }
  
  /// Получить размер базы данных
  Future<int> getDatabaseSize() async {
    return await _isarService.getDatabaseSize();
  }

  /// ✅ НОВОЕ: Умный мерж сообщений с сервера
  /// Локальная БД - источник истины для статусов
  /// Добавляет только новые сообщения, не перезаписывает существующие
  Future<List<MessageModel>> mergeWithServerMessages(
    String chatId,
    List<MessageModel> serverMessages,
  ) async {
    try {
      if (_isar == null) {
        await init();
      }

      // Загружаем существующие сообщения из БД
      final existingMessages = await loadMessages(chatId);
      final existingMap = <String, MessageModel>{};
      for (final msg in existingMessages) {
        existingMap[msg.id] = msg;
      }

      final newMessages = <MessageModel>[];
      final updatedMessages = <MessageModel>[];

      for (final serverMsg in serverMessages) {
        if (!existingMap.containsKey(serverMsg.id)) {
          // Новое сообщение - добавляем
          newMessages.add(serverMsg);
          existingMap[serverMsg.id] = serverMsg;
        } else {
          // Существующее сообщение - проверяем нужно ли обновить
          final existingMsg = existingMap[serverMsg.id]!;
          
          // Обновляем только deliveredAt и readAt если они новые
          bool needsUpdate = false;
          MessageModel updatedMsg = existingMsg;
          
          if (serverMsg.deliveredAt != null && existingMsg.deliveredAt == null) {
            updatedMsg = updatedMsg.copyWith(
              deliveredAt: serverMsg.deliveredAt,
              status: MessageStatus.delivered,
            );
            needsUpdate = true;
          }
          
          if (serverMsg.readAt != null && existingMsg.readAt == null) {
            updatedMsg = updatedMsg.copyWith(
              readAt: serverMsg.readAt,
              status: MessageStatus.read,
            );
            needsUpdate = true;
          }
          
          if (needsUpdate) {
            updatedMessages.add(updatedMsg);
            existingMap[serverMsg.id] = updatedMsg;
          }
        }
      }

      // Сохраняем новые сообщения
      if (newMessages.isNotEmpty) {
        final entities = newMessages.map((msg) {
          final entity = MessageEntity.fromModel(
            msg,
            encryptedContent: msg.isEncrypted ? msg.content : null, // Сохраняем зашифрованный контент
            messageOrder: newMessages.indexOf(msg), // Порядок в списке новых сообщений
          );
          entity.chatId = chatId;
          return entity;
        }).toList();

        await _isar!.writeTxn(() async {
          await _isar!.messageEntitys.putAll(entities);
        });

        AppLogger.d('💾 Added ${newMessages.length} new messages for chat $chatId', 'IsarMessageStorage');
      }

      // Обновляем существующие сообщения
      if (updatedMessages.isNotEmpty) {
        for (final msg in updatedMessages) {
          await updateMessage(chatId, msg);
        }
        AppLogger.d('🔄 Updated ${updatedMessages.length} messages for chat $chatId', 'IsarMessageStorage');
      }

      // Возвращаем все сообщения отсортированные
      final allMessages = existingMap.values.toList()
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      
      AppLogger.d('📊 Merge result: ${existingMessages.length} existing + ${newMessages.length} new = ${allMessages.length} total', 'IsarMessageStorage');
      
      return allMessages;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to merge messages for chat $chatId', 'IsarMessageStorage', e, stackTrace);
      return [];
    }
  }

  /// ✅ НОВОЕ: Обновить статус сообщения по ID
  Future<void> updateMessageStatus(String messageId, MessageStatus status, {
    DateTime? deliveredAt,
    DateTime? readAt,
  }) async {
    try {
      if (_isar == null) {
        await init();
      }

      final existing = await _isar!.messageEntitys
          .filter()
          .messageIdEqualTo(messageId)
          .findFirst();
      
      if (existing != null) {
        final model = existing.toModel();
        final updated = model.copyWith(
          status: status,
          deliveredAt: deliveredAt ?? model.deliveredAt,
          readAt: readAt ?? model.readAt,
        );
        
        final entity = MessageEntity.fromModel(updated);
        entity.id = existing.id;
        entity.chatId = existing.chatId;
        
        await _isar!.writeTxn(() async {
          await _isar!.messageEntitys.put(entity);
        });
        
        AppLogger.d('✅ Updated message status: $messageId -> $status', 'IsarMessageStorage');
      }
    } catch (e, stackTrace) {
      AppLogger.e('Failed to update message status: $messageId', 'IsarMessageStorage', e, stackTrace);
    }
  }

  /// ✅ НОВОЕ: Получить сообщение по ID с chatId
  Future<MessageModel?> getMessageById(String chatId, String messageId) async {
    try {
      if (_isar == null) {
        await init();
      }

      final entity = await _isar!.messageEntitys
          .filter()
          .chatIdEqualTo(chatId)
          .messageIdEqualTo(messageId)
          .findFirst();
      
      return entity?.toModel();
    } catch (e) {
      AppLogger.e('Failed to get message by ID: $messageId', 'IsarMessageStorage', e);
      return null;
    }
  }

  /// ✅ НОВОЕ: Проверить существует ли сообщение
  Future<bool> messageExists(String messageId) async {
    try {
      if (_isar == null) {
        await init();
      }

      final count = await _isar!.messageEntitys
          .filter()
          .messageIdEqualTo(messageId)
          .count();
      
      return count > 0;
    } catch (e) {
      AppLogger.e('Failed to check message existence: $messageId', 'IsarMessageStorage', e);
      return false;
    }
  }
}