import '../entities/message_entity.dart';

/// Интерфейс репозитория сообщений
/// Определяет контракт для работы с сообщениями
/// Реализация находится в data слое
abstract class MessageRepository {
  /// Получить сообщения чата с пагинацией
  Future<List<MessageEntity>> getMessages({
    required String chatId,
    required int page,
    int limit = 50,
    bool isGroup = false,
  });

  /// Отправить сообщение
  Future<MessageEntity> sendMessage({
    required String chatId,
    required String content,
    required String senderId,
    bool isGroup = false,
    String? replyToId,
    String messageType = 'text',
  });

  /// Получить сообщение по ID
  Future<MessageEntity?> getMessageById(String messageId);

  /// Обновить статус сообщения
  Future<void> updateMessageStatus({
    required String messageId,
    required MessageEntityStatus status,
  });

  /// Удалить сообщение
  Future<void> deleteMessage(String messageId);

  /// Очистить историю чата
  Future<void> clearChatHistory(String chatId);

  /// Получить количество непрочитанных сообщений
  Future<int> getUnreadCount(String chatId);

  /// Пометить сообщения как прочитанные
  Future<void> markAsRead({
    required String chatId,
    required List<String> messageIds,
  });

  /// Получить последнее сообщение чата
  Future<MessageEntity?> getLastMessage(String chatId);

  /// Поиск сообщений
  Future<List<MessageEntity>> searchMessages({
    required String query,
    String? chatId,
    int limit = 50,
  });

  /// Подписка на новые сообщения
  Stream<MessageEntity> watchNewMessages(String chatId);

  /// Подписка на обновления статуса сообщений
  Stream<MessageEntity> watchMessageStatusUpdates(String chatId);
}

/// Интерфейс для шифрования сообщений
/// Используется репозиторием для E2E шифрования
abstract class MessageEncryptionService {
  /// Зашифровать сообщение для получателя
  Future<String> encrypt({
    required String plaintext,
    required String recipientId,
    required String recipientPublicKey,
  });

  /// Расшифровать полученное сообщение
  Future<String> decrypt({
    required String payload,
    required String senderId,
    String? senderPublicKey,
  });

  /// Получить публичный ключ получателя
  Future<String?> getRecipientPublicKey(String recipientId);
}

/// Интерфейс для локального хранения сообщений
abstract class MessageLocalStorage {
  /// Сохранить сообщения
  Future<void> saveMessages(String chatId, List<MessageEntity> messages);

  /// Загрузить сообщения
  Future<List<MessageEntity>> loadMessages(String chatId);

  /// Добавить сообщение
  Future<void> addMessage(String chatId, MessageEntity message);

  /// Обновить сообщение
  Future<void> updateMessage(String chatId, MessageEntity message);

  /// Удалить сообщение
  Future<void> deleteMessage(String chatId, String messageId);

  /// Очистить чат
  Future<void> clearChat(String chatId);

  /// Получить количество сообщений
  Future<int> getMessageCount(String chatId);
}

/// Интерфейс для удалённого API сообщений
abstract class MessageRemoteApi {
  /// Получить историю сообщений
  Future<List<MessageEntity>> getHistory({
    required String chatId,
    required int limit,
    required int offset,
    bool isGroup = false,
  });

  /// Отправить сообщение через WebSocket
  Future<String> sendMessage({
    required String recipientId,
    required String payload,
    required String messageType,
    String? senderPublicKey,
    int? chatId,
  });

  /// Подтвердить доставку
  Future<void> confirmDelivery(String messageId);

  /// Подтвердить прочтение
  Future<void> confirmRead(List<String> messageIds);
}