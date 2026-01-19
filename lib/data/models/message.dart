import 'package:freezed_annotation/freezed_annotation.dart';

part 'message.freezed.dart';
part 'message.g.dart';

/// Custom converter for DateTime to handle both int (timestamp) and String (ISO 8601)
class TimestampConverter implements JsonConverter<DateTime?, dynamic> {
  const TimestampConverter();

  @override
  DateTime? fromJson(dynamic value) {
    if (value == null) return null;
    
    if (value is int) {
      // Handle timestamp in milliseconds or seconds
      if (value > 10000000000) {
        // Timestamp in milliseconds
        return DateTime.fromMillisecondsSinceEpoch(value);
      } else {
        // Timestamp in seconds
        return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      }
    }
    
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return null;
      }
    }
    
    return null;
  }

  @override
  dynamic toJson(DateTime? value) => value?.toIso8601String();
}

@freezed
class Message with _$Message {
  const factory Message({
    required String id,
    String? senderId,
    String? chatId,
    String? recipientId,
    required String type, // 'text' | 'image' | 'video' | 'audio' | 'file'
    @Default('') String content,  // Защита от null - default пустая строка
    String? encryptedContent,
    Map<String, dynamic>? metadata,
    @TimestampConverter() DateTime? timestamp,
    @Default(false) bool isRead,
    @Default(false) bool isDelivered,
    @Default(false) bool isEdited,
    @Default(false) bool isDeleted,
    @Default(false) bool isPinned,
    String? replyToId,
    List<String>? reactions,
    Map<String, dynamic>? attachments,
  }) = _Message;

  factory Message.fromJson(Map<String, dynamic> json) =>
      _$MessageFromJson(json);
}

@freezed
class MessageReaction with _$MessageReaction {
  const factory MessageReaction({
    required String messageId,
    required String userId,
    required String emoji,
    DateTime? timestamp,
  }) = _MessageReaction;

  factory MessageReaction.fromJson(Map<String, dynamic> json) =>
      _$MessageReactionFromJson(json);
}

@freezed
class MessageReadStatus with _$MessageReadStatus {
  const factory MessageReadStatus({
    required String messageId,
    required String userId,
    DateTime? readAt,
  }) = _MessageReadStatus;

  factory MessageReadStatus.fromJson(Map<String, dynamic> json) =>
      _$MessageReadStatusFromJson(json);
}
