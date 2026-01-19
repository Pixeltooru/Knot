/// Доменная сущность сообщения
/// Представляет бизнес-объект без зависимости от источника данных
class MessageEntity {
  final String id;
  final String? chatId;
  final String senderId;
  final String? recipientId;
  final String content;
  final DateTime timestamp;
  final MessageEntityStatus status;
  final MessageEntityType type;
  final String? replyToId;
  final bool isEncrypted;
  final Map<String, dynamic>? metadata;

  MessageEntity({
    required this.id,
    this.chatId,
    required this.senderId,
    this.recipientId,
    required this.content,
    required this.timestamp,
    this.status = MessageEntityStatus.sending,
    this.type = MessageEntityType.text,
    this.replyToId,
    this.isEncrypted = false,
    this.metadata,
  });

  MessageEntity copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? recipientId,
    String? content,
    DateTime? timestamp,
    MessageEntityStatus? status,
    MessageEntityType? type,
    String? replyToId,
    bool? isEncrypted,
    Map<String, dynamic>? metadata,
  }) {
    return MessageEntity(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      recipientId: recipientId ?? this.recipientId,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      type: type ?? this.type,
      replyToId: replyToId ?? this.replyToId,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Проверка, является ли сообщение исходящим
  bool isOutgoing(String currentUserId) => senderId == currentUserId;

  /// Проверка, является ли сообщение входящим
  bool isIncoming(String currentUserId) => senderId != currentUserId;

  /// Проверка, доставлено ли сообщение
  bool get isDelivered => status == MessageEntityStatus.delivered || status == MessageEntityStatus.read;

  /// Проверка, прочитано ли сообщение
  bool get isRead => status == MessageEntityStatus.read;

  /// Проверка, отправляется ли сообщение
  bool get isSending => status == MessageEntityStatus.sending;

  /// Проверка, не удалось ли отправить сообщение
  bool get isFailed => status == MessageEntityStatus.failed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageEntity &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'MessageEntity{id: $id, senderId: $senderId, status: $status, type: $type}';
  }
}

/// Статус сообщения
enum MessageEntityStatus {
  /// Отправляется
  sending,
  
  /// Отправлено на сервер
  sent,
  
  /// Доставлено получателю
  delivered,
  
  /// Прочитано получателем
  read,
  
  /// Ошибка отправки
  failed,
}

/// Тип сообщения
enum MessageEntityType {
  /// Текстовое сообщение
  text,
  
  /// Изображение
  image,
  
  /// Видео
  video,
  
  /// Аудио
  audio,
  
  /// Файл
  file,
  
  /// Голосовое сообщение
  voice,
  
  /// Стикер
  sticker,
  
  /// Системное сообщение
  system,
}

/// Расширение для конвертации статуса
extension MessageEntityStatusExtension on MessageEntityStatus {
  String get name {
    switch (this) {
      case MessageEntityStatus.sending:
        return 'sending';
      case MessageEntityStatus.sent:
        return 'sent';
      case MessageEntityStatus.delivered:
        return 'delivered';
      case MessageEntityStatus.read:
        return 'read';
      case MessageEntityStatus.failed:
        return 'failed';
    }
  }

  static MessageEntityStatus fromString(String value) {
    switch (value) {
      case 'sending':
        return MessageEntityStatus.sending;
      case 'sent':
        return MessageEntityStatus.sent;
      case 'delivered':
        return MessageEntityStatus.delivered;
      case 'read':
        return MessageEntityStatus.read;
      case 'failed':
        return MessageEntityStatus.failed;
      default:
        return MessageEntityStatus.sending;
    }
  }
}

/// Расширение для конвертации типа
extension MessageEntityTypeExtension on MessageEntityType {
  String get name {
    switch (this) {
      case MessageEntityType.text:
        return 'text';
      case MessageEntityType.image:
        return 'image';
      case MessageEntityType.video:
        return 'video';
      case MessageEntityType.audio:
        return 'audio';
      case MessageEntityType.file:
        return 'file';
      case MessageEntityType.voice:
        return 'voice';
      case MessageEntityType.sticker:
        return 'sticker';
      case MessageEntityType.system:
        return 'system';
    }
  }

  static MessageEntityType fromString(String value) {
    switch (value) {
      case 'text':
        return MessageEntityType.text;
      case 'image':
        return MessageEntityType.image;
      case 'video':
        return MessageEntityType.video;
      case 'audio':
        return MessageEntityType.audio;
      case 'file':
        return MessageEntityType.file;
      case 'voice':
        return MessageEntityType.voice;
      case 'sticker':
        return MessageEntityType.sticker;
      case 'system':
        return MessageEntityType.system;
      default:
        return MessageEntityType.text;
    }
  }
}