import 'dart:convert';
import 'package:isar/isar.dart';
import '../../models/message_model.dart';

part 'message_entity.g.dart';

/// Isar Entity для хранения сообщений
/// Заменяет Hive для более надежного хранения без проблем с file lock
@collection
class MessageEntity {
  Id id = Isar.autoIncrement;
  
  /// Уникальный ID сообщения (от сервера)
  @Index(unique: true, replace: true)
  late String messageId;
  
  /// ID чата
  @Index()
  late String chatId;

  /// ID MHP2 сообщения
  @Index()
  String? mhp2Id;
  
  /// ID отправителя
  @Index()
  late String senderId;
  
  /// ID получателя
  String? recipientId;
  
  /// Расшифрованный контент сообщения
  late String content;

  /// Зашифрованный контент сообщения (для хранения оригинала)
  String? encryptedContent;

  /// Секретный ключ, использованный для расшифровки
  String? secretKey;

  /// Порядок сообщения в чате (для сортировки)
  @Index()
  int? messageOrder;
  
  /// Тип сообщения (text, image, video, audio, file, voice, location, contact, sticker)
  @Enumerated(EnumType.name)
  late MessageTypeEnum type;
  
  /// Статус сообщения (sending, sent, delivered, read, failed, rejected)
  @Enumerated(EnumType.name)
  late MessageStatusEnum status;
  
  /// Время отправки
  @Index()
  late DateTime timestamp;
  
  /// Время редактирования
  DateTime? editedAt;
  
  /// Время доставки
  DateTime? deliveredAt;
  
  /// Время прочтения
  DateTime? readAt;
  
  /// ID сообщения, на которое отвечаем
  String? replyToId;
  
  /// Вложения в JSON формате
  String? attachmentsJson;
  
  /// Метаданные в JSON формате
  String? metadataJson;
  
  /// Зашифровано ли сообщение
  late bool isEncrypted;
  
  /// Время последнего обновления записи
  @Index()
  late DateTime updatedAt;
  
  /// Конвертация из MessageModel
  static MessageEntity fromModel(MessageModel model, {
    String? encryptedContent,
    String? secretKey,
    String? mhp2Id,
    int? messageOrder,
  }) {
    final entity = MessageEntity()
      ..messageId = model.id
      ..chatId = model.chatId ?? ''
      ..senderId = model.senderId
      ..recipientId = model.recipientId
      ..content = model.content  // Расшифрованный контент
      ..encryptedContent = encryptedContent  // Зашифрованный контент
      ..secretKey = secretKey  // Ключ шифрования
      ..mhp2Id = mhp2Id  // ID MHP2
      ..messageOrder = messageOrder  // Порядок сообщения
      ..type = _convertType(model.type)
      ..status = _convertStatus(model.status)
      ..timestamp = model.timestamp
      ..editedAt = model.editedAt
      ..deliveredAt = model.deliveredAt
      ..readAt = model.readAt
      ..replyToId = model.replyToId
      ..isEncrypted = model.isEncrypted
      ..updatedAt = DateTime.now();

    // Сериализуем вложения
    if (model.attachments != null && model.attachments!.isNotEmpty) {
      entity.attachmentsJson = _serializeAttachments(model.attachments!);
    }

    // Сериализуем метаданные
    if (model.metadata != null && model.metadata!.isNotEmpty) {
      entity.metadataJson = _serializeMetadata(model.metadata!);
    }

    return entity;
  }
  
  /// Конвертация в MessageModel
  MessageModel toModel() {
    return MessageModel(
      id: messageId,
      chatId: chatId.isNotEmpty ? chatId : null,
      senderId: senderId,
      recipientId: recipientId,
      content: content,  // Всегда возвращаем расшифрованный контент
      type: _convertTypeBack(type),
      status: _convertStatusBack(status),
      timestamp: timestamp,
      editedAt: editedAt,
      deliveredAt: deliveredAt,
      readAt: readAt,
      replyToId: replyToId,
      attachments: attachmentsJson != null ? _deserializeAttachments(attachmentsJson!) : null,
      metadata: metadataJson != null ? _deserializeMetadata(metadataJson!) : null,
      isEncrypted: isEncrypted,
    );
  }
  
  // Конвертация типов
  static MessageTypeEnum _convertType(MessageType type) {
    switch (type) {
      case MessageType.text:
        return MessageTypeEnum.text;
      case MessageType.image:
        return MessageTypeEnum.image;
      case MessageType.video:
        return MessageTypeEnum.video;
      case MessageType.audio:
        return MessageTypeEnum.audio;
      case MessageType.file:
        return MessageTypeEnum.file;
      case MessageType.voice:
        return MessageTypeEnum.voice;
      case MessageType.location:
        return MessageTypeEnum.location;
      case MessageType.contact:
        return MessageTypeEnum.contact;
      case MessageType.sticker:
        return MessageTypeEnum.sticker;
      case MessageType.system:
        return MessageTypeEnum.system;
    }
  }
  
  static MessageType _convertTypeBack(MessageTypeEnum type) {
    switch (type) {
      case MessageTypeEnum.text:
        return MessageType.text;
      case MessageTypeEnum.image:
        return MessageType.image;
      case MessageTypeEnum.video:
        return MessageType.video;
      case MessageTypeEnum.audio:
        return MessageType.audio;
      case MessageTypeEnum.file:
        return MessageType.file;
      case MessageTypeEnum.voice:
        return MessageType.voice;
      case MessageTypeEnum.location:
        return MessageType.location;
      case MessageTypeEnum.contact:
        return MessageType.contact;
      case MessageTypeEnum.sticker:
        return MessageType.sticker;
      case MessageTypeEnum.system:
        return MessageType.system;
    }
  }
  
  static MessageStatusEnum _convertStatus(MessageStatus status) {
    switch (status) {
      case MessageStatus.sending:
        return MessageStatusEnum.sending;
      case MessageStatus.sent:
        return MessageStatusEnum.sent;
      case MessageStatus.delivered:
        return MessageStatusEnum.delivered;
      case MessageStatus.read:
        return MessageStatusEnum.read;
      case MessageStatus.failed:
        return MessageStatusEnum.failed;
      case MessageStatus.rejected:
        return MessageStatusEnum.rejected;
    }
  }
  
  static MessageStatus _convertStatusBack(MessageStatusEnum status) {
    switch (status) {
      case MessageStatusEnum.sending:
        return MessageStatus.sending;
      case MessageStatusEnum.sent:
        return MessageStatus.sent;
      case MessageStatusEnum.delivered:
        return MessageStatus.delivered;
      case MessageStatusEnum.read:
        return MessageStatus.read;
      case MessageStatusEnum.failed:
        return MessageStatus.failed;
      case MessageStatusEnum.rejected:
        return MessageStatus.rejected;
    }
  }
  
  // Сериализация вложений
  static String _serializeAttachments(List<AttachmentModel> attachments) {
    final list = attachments.map((a) => a.toJson()).toList();
    return jsonEncode(list);
  }
  
  static List<AttachmentModel>? _deserializeAttachments(String jsonStr) {
    try {
      final list = jsonDecode(jsonStr) as List<dynamic>;
      return list.map((item) => AttachmentModel.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      return null;
    }
  }
  
  static String _serializeMetadata(Map<String, dynamic> metadata) {
    return jsonEncode(metadata);
  }
  
  static Map<String, dynamic>? _deserializeMetadata(String jsonStr) {
    try {
      return jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }
}

/// Enum для типа сообщения (для Isar)
enum MessageTypeEnum {
  text,
  image,
  video,
  audio,
  file,
  voice,
  location,
  contact,
  sticker,
  system,
}

/// Enum для статуса сообщения (для Isar)
enum MessageStatusEnum {
  sending,
  sent,
  delivered,
  read,
  failed,
  rejected,
}