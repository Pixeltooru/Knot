import '../../core/constants/app_constants.dart';

// Реэкспортируем enum'ы для удобства использования
export '../../core/constants/app_constants.dart' show MessageStatus, MessageType;

/// Модель сообщения
class MessageModel {
  final String id;
  final String? chatId;
  final String senderId;
  final String? recipientId;
  final String content; // Контент сообщения (может быть зашифрованным или расшифрованным)
  final MessageType type;
  final MessageStatus status;
  final DateTime timestamp;
  final DateTime? editedAt;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final String? replyToId;
  final List<AttachmentModel>? attachments;
  final Map<String, dynamic>? metadata;
  final bool isEncrypted;
  final String? encryptionType;
  
  MessageModel({
    required this.id,
    this.chatId,
    required this.senderId,
    this.recipientId,
    required this.content,
    this.type = MessageType.text,
    this.status = MessageStatus.sending,
    required this.timestamp,
    this.editedAt,
    this.deliveredAt,
    this.readAt,
    this.replyToId,
    this.attachments,
    this.metadata,
    this.isEncrypted = false,
    this.encryptionType,
  });
  
  /// Создание из JSON
  factory MessageModel.fromJson(Map<String, dynamic> json) {
    // Поддержка разных форматов контента от сервера
    String content = '';
    bool isEncrypted = true;
    
    if (json['content'] != null) {
      content = json['content'].toString();
      isEncrypted = false;
    } else if (json['encrypted_content'] != null) {
      content = json['encrypted_content'].toString();
      isEncrypted = true;
    } else if (json['payload'] != null) {
      content = json['payload'].toString();
      isEncrypted = true;
    }
    
    // Определяем статус на основе is_read/is_delivered
    MessageStatus status = MessageStatus.sent;
    if (json['is_read'] == true) {
      status = MessageStatus.read;
    } else if (json['is_delivered'] == true) {
      status = MessageStatus.delivered;
    } else if (json['status'] != null) {
      status = _parseStatus(json['status']);
    }
    
    return MessageModel(
      id: json['id']?.toString() ?? json['message_id']?.toString() ?? '',
      chatId: json['chat_id']?.toString(),
      senderId: json['sender_id']?.toString() ?? json['from']?.toString() ?? '',
      recipientId: json['recipient_id']?.toString() ?? json['to']?.toString(),
      content: content,
      type: _parseType(json['type'] ?? json['message_type']),
      status: status,
      timestamp: _parseDateTime(json['timestamp']) ??
                 _parseDateTime(json['created_at']) ??
                 DateTime.now(),
      editedAt: _parseDateTime(json['edited_at']),
      deliveredAt: _parseDateTime(json['delivered_at']),
      readAt: _parseDateTime(json['read_at']),
      replyToId: json['reply_to_id']?.toString(),
      attachments: json['attachments'] != null
          ? (json['attachments'] as List)
              .map((a) => AttachmentModel.fromJson(a))
              .toList()
          : null,
      metadata: json['metadata'] ?? json['sender'],  // Сохраняем sender info в metadata
      isEncrypted: isEncrypted,
      encryptionType: json['encryption_type'] ?? 'rsa_aes',
    );
  }
  
  /// Конвертация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chat_id': chatId,
      'sender_id': senderId,
      'recipient_id': recipientId,
      'content': content,
      'type': type.name,
      'status': status.name,
      'timestamp': timestamp.toIso8601String(),
      'edited_at': editedAt?.toIso8601String(),
      'delivered_at': deliveredAt?.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
      'reply_to_id': replyToId,
      'attachments': attachments?.map((a) => a.toJson()).toList(),
      'metadata': metadata,
      'is_encrypted': isEncrypted,
      'encryption_type': encryptionType,
    };
  }
  
  /// Копирование с изменениями
  MessageModel copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? recipientId,
    String? content,
    MessageType? type,
    MessageStatus? status,
    DateTime? timestamp,
    DateTime? editedAt,
    DateTime? deliveredAt,
    DateTime? readAt,
    String? replyToId,
    List<AttachmentModel>? attachments,
    Map<String, dynamic>? metadata,
    bool? isEncrypted,
    String? encryptionType,
  }) {
    return MessageModel(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      recipientId: recipientId ?? this.recipientId,
      content: content ?? this.content,
      type: type ?? this.type,
      status: status ?? this.status,
      timestamp: timestamp ?? this.timestamp,
      editedAt: editedAt ?? this.editedAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      replyToId: replyToId ?? this.replyToId,
      attachments: attachments ?? this.attachments,
      metadata: metadata ?? this.metadata,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      encryptionType: encryptionType ?? this.encryptionType,
    );
  }
  
  /// Это мое сообщение?
  bool isMine(String myUserId) => senderId == myUserId;
  
  /// Парсинг типа
  static MessageType _parseType(String? type) {
    switch (type?.toLowerCase()) {
      case 'text':
        return MessageType.text;
      case 'image':
        return MessageType.image;
      case 'video':
        return MessageType.video;
      case 'audio':
        return MessageType.audio;
      case 'file':
        return MessageType.file;
      case 'voice':
        return MessageType.voice;
      case 'location':
        return MessageType.location;
      case 'contact':
        return MessageType.contact;
      case 'sticker':
        return MessageType.sticker;
      default:
        return MessageType.text;
    }
  }
  
  /// Парсинг статуса
  static MessageStatus _parseStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'sent':
        return MessageStatus.sent;
      case 'delivered':
        return MessageStatus.delivered;
      case 'read':
        return MessageStatus.read;
      case 'failed':
        return MessageStatus.failed;
      case 'rejected':
        return MessageStatus.rejected;
      default:
        return MessageStatus.sending;
    }
  }
  
  /// Безопасный парсинг DateTime
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    try {
      if (value is String) {
        return DateTime.parse(value);
      } else if (value is int) {
        // Если передан timestamp в миллисекундах
        return DateTime.fromMillisecondsSinceEpoch(value);
      }
    } catch (e) {
      // Логируем ошибку парсинга, но не падаем
      // В production используем логгер вместо print
      // AppLogger.w('Error parsing DateTime', 'MessageModel', e);
    }
    return null;
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MessageModel && other.id == id;
  }
  
  @override
  int get hashCode => id.hashCode;
}

/// Модель вложения
class AttachmentModel {
  final String id;
  final String type; // image, video, audio, file
  final String url;
  final String? thumbnailUrl;
  final String? fileName;
  final int? fileSize;
  final int? width;
  final int? height;
  final int? duration; // Для аудио/видео
  
  AttachmentModel({
    required this.id,
    required this.type,
    required this.url,
    this.thumbnailUrl,
    this.fileName,
    this.fileSize,
    this.width,
    this.height,
    this.duration,
  });
  
  factory AttachmentModel.fromJson(Map<String, dynamic> json) {
    return AttachmentModel(
      id: json['id'] ?? '',
      type: json['type'] ?? 'file',
      url: json['url'] ?? '',
      thumbnailUrl: json['thumbnail_url'],
      fileName: json['file_name'],
      fileSize: json['file_size'],
      width: json['width'],
      height: json['height'],
      duration: json['duration'],
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'url': url,
      'thumbnail_url': thumbnailUrl,
      'file_name': fileName,
      'file_size': fileSize,
      'width': width,
      'height': height,
      'duration': duration,
    };
  }
}
