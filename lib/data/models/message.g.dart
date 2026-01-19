// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MessageImpl _$$MessageImplFromJson(Map<String, dynamic> json) =>
    _$MessageImpl(
      id: json['id'] as String,
      senderId: json['senderId'] as String?,
      chatId: json['chatId'] as String?,
      recipientId: json['recipientId'] as String?,
      type: json['type'] as String,
      content: json['content'] as String? ?? '',
      encryptedContent: json['encryptedContent'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
      timestamp: const TimestampConverter().fromJson(json['timestamp']),
      isRead: json['isRead'] as bool? ?? false,
      isDelivered: json['isDelivered'] as bool? ?? false,
      isEdited: json['isEdited'] as bool? ?? false,
      isDeleted: json['isDeleted'] as bool? ?? false,
      isPinned: json['isPinned'] as bool? ?? false,
      replyToId: json['replyToId'] as String?,
      reactions: (json['reactions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      attachments: json['attachments'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$$MessageImplToJson(_$MessageImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'senderId': instance.senderId,
      'chatId': instance.chatId,
      'recipientId': instance.recipientId,
      'type': instance.type,
      'content': instance.content,
      'encryptedContent': instance.encryptedContent,
      'metadata': instance.metadata,
      'timestamp': const TimestampConverter().toJson(instance.timestamp),
      'isRead': instance.isRead,
      'isDelivered': instance.isDelivered,
      'isEdited': instance.isEdited,
      'isDeleted': instance.isDeleted,
      'isPinned': instance.isPinned,
      'replyToId': instance.replyToId,
      'reactions': instance.reactions,
      'attachments': instance.attachments,
    };

_$MessageReactionImpl _$$MessageReactionImplFromJson(
        Map<String, dynamic> json) =>
    _$MessageReactionImpl(
      messageId: json['messageId'] as String,
      userId: json['userId'] as String,
      emoji: json['emoji'] as String,
      timestamp: json['timestamp'] == null
          ? null
          : DateTime.parse(json['timestamp'] as String),
    );

Map<String, dynamic> _$$MessageReactionImplToJson(
        _$MessageReactionImpl instance) =>
    <String, dynamic>{
      'messageId': instance.messageId,
      'userId': instance.userId,
      'emoji': instance.emoji,
      'timestamp': instance.timestamp?.toIso8601String(),
    };

_$MessageReadStatusImpl _$$MessageReadStatusImplFromJson(
        Map<String, dynamic> json) =>
    _$MessageReadStatusImpl(
      messageId: json['messageId'] as String,
      userId: json['userId'] as String,
      readAt: json['readAt'] == null
          ? null
          : DateTime.parse(json['readAt'] as String),
    );

Map<String, dynamic> _$$MessageReadStatusImplToJson(
        _$MessageReadStatusImpl instance) =>
    <String, dynamic>{
      'messageId': instance.messageId,
      'userId': instance.userId,
      'readAt': instance.readAt?.toIso8601String(),
    };
