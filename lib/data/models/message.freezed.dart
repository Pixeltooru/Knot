// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'message.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

Message _$MessageFromJson(Map<String, dynamic> json) {
  return _Message.fromJson(json);
}

/// @nodoc
mixin _$Message {
  String get id => throw _privateConstructorUsedError;
  String? get senderId => throw _privateConstructorUsedError;
  String? get chatId => throw _privateConstructorUsedError;
  String? get recipientId => throw _privateConstructorUsedError;
  String get type =>
      throw _privateConstructorUsedError; // 'text' | 'image' | 'video' | 'audio' | 'file'
  String get content =>
      throw _privateConstructorUsedError; // Защита от null - default пустая строка
  String? get encryptedContent => throw _privateConstructorUsedError;
  Map<String, dynamic>? get metadata => throw _privateConstructorUsedError;
  @TimestampConverter()
  DateTime? get timestamp => throw _privateConstructorUsedError;
  bool get isRead => throw _privateConstructorUsedError;
  bool get isDelivered => throw _privateConstructorUsedError;
  bool get isEdited => throw _privateConstructorUsedError;
  bool get isDeleted => throw _privateConstructorUsedError;
  bool get isPinned => throw _privateConstructorUsedError;
  String? get replyToId => throw _privateConstructorUsedError;
  List<String>? get reactions => throw _privateConstructorUsedError;
  Map<String, dynamic>? get attachments => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $MessageCopyWith<Message> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MessageCopyWith<$Res> {
  factory $MessageCopyWith(Message value, $Res Function(Message) then) =
      _$MessageCopyWithImpl<$Res, Message>;
  @useResult
  $Res call(
      {String id,
      String? senderId,
      String? chatId,
      String? recipientId,
      String type,
      String content,
      String? encryptedContent,
      Map<String, dynamic>? metadata,
      @TimestampConverter() DateTime? timestamp,
      bool isRead,
      bool isDelivered,
      bool isEdited,
      bool isDeleted,
      bool isPinned,
      String? replyToId,
      List<String>? reactions,
      Map<String, dynamic>? attachments});
}

/// @nodoc
class _$MessageCopyWithImpl<$Res, $Val extends Message>
    implements $MessageCopyWith<$Res> {
  _$MessageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? senderId = freezed,
    Object? chatId = freezed,
    Object? recipientId = freezed,
    Object? type = null,
    Object? content = null,
    Object? encryptedContent = freezed,
    Object? metadata = freezed,
    Object? timestamp = freezed,
    Object? isRead = null,
    Object? isDelivered = null,
    Object? isEdited = null,
    Object? isDeleted = null,
    Object? isPinned = null,
    Object? replyToId = freezed,
    Object? reactions = freezed,
    Object? attachments = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      senderId: freezed == senderId
          ? _value.senderId
          : senderId // ignore: cast_nullable_to_non_nullable
              as String?,
      chatId: freezed == chatId
          ? _value.chatId
          : chatId // ignore: cast_nullable_to_non_nullable
              as String?,
      recipientId: freezed == recipientId
          ? _value.recipientId
          : recipientId // ignore: cast_nullable_to_non_nullable
              as String?,
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      encryptedContent: freezed == encryptedContent
          ? _value.encryptedContent
          : encryptedContent // ignore: cast_nullable_to_non_nullable
              as String?,
      metadata: freezed == metadata
          ? _value.metadata
          : metadata // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
      timestamp: freezed == timestamp
          ? _value.timestamp
          : timestamp // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      isRead: null == isRead
          ? _value.isRead
          : isRead // ignore: cast_nullable_to_non_nullable
              as bool,
      isDelivered: null == isDelivered
          ? _value.isDelivered
          : isDelivered // ignore: cast_nullable_to_non_nullable
              as bool,
      isEdited: null == isEdited
          ? _value.isEdited
          : isEdited // ignore: cast_nullable_to_non_nullable
              as bool,
      isDeleted: null == isDeleted
          ? _value.isDeleted
          : isDeleted // ignore: cast_nullable_to_non_nullable
              as bool,
      isPinned: null == isPinned
          ? _value.isPinned
          : isPinned // ignore: cast_nullable_to_non_nullable
              as bool,
      replyToId: freezed == replyToId
          ? _value.replyToId
          : replyToId // ignore: cast_nullable_to_non_nullable
              as String?,
      reactions: freezed == reactions
          ? _value.reactions
          : reactions // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      attachments: freezed == attachments
          ? _value.attachments
          : attachments // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MessageImplCopyWith<$Res> implements $MessageCopyWith<$Res> {
  factory _$$MessageImplCopyWith(
          _$MessageImpl value, $Res Function(_$MessageImpl) then) =
      __$$MessageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String? senderId,
      String? chatId,
      String? recipientId,
      String type,
      String content,
      String? encryptedContent,
      Map<String, dynamic>? metadata,
      @TimestampConverter() DateTime? timestamp,
      bool isRead,
      bool isDelivered,
      bool isEdited,
      bool isDeleted,
      bool isPinned,
      String? replyToId,
      List<String>? reactions,
      Map<String, dynamic>? attachments});
}

/// @nodoc
class __$$MessageImplCopyWithImpl<$Res>
    extends _$MessageCopyWithImpl<$Res, _$MessageImpl>
    implements _$$MessageImplCopyWith<$Res> {
  __$$MessageImplCopyWithImpl(
      _$MessageImpl _value, $Res Function(_$MessageImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? senderId = freezed,
    Object? chatId = freezed,
    Object? recipientId = freezed,
    Object? type = null,
    Object? content = null,
    Object? encryptedContent = freezed,
    Object? metadata = freezed,
    Object? timestamp = freezed,
    Object? isRead = null,
    Object? isDelivered = null,
    Object? isEdited = null,
    Object? isDeleted = null,
    Object? isPinned = null,
    Object? replyToId = freezed,
    Object? reactions = freezed,
    Object? attachments = freezed,
  }) {
    return _then(_$MessageImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      senderId: freezed == senderId
          ? _value.senderId
          : senderId // ignore: cast_nullable_to_non_nullable
              as String?,
      chatId: freezed == chatId
          ? _value.chatId
          : chatId // ignore: cast_nullable_to_non_nullable
              as String?,
      recipientId: freezed == recipientId
          ? _value.recipientId
          : recipientId // ignore: cast_nullable_to_non_nullable
              as String?,
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      encryptedContent: freezed == encryptedContent
          ? _value.encryptedContent
          : encryptedContent // ignore: cast_nullable_to_non_nullable
              as String?,
      metadata: freezed == metadata
          ? _value._metadata
          : metadata // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
      timestamp: freezed == timestamp
          ? _value.timestamp
          : timestamp // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      isRead: null == isRead
          ? _value.isRead
          : isRead // ignore: cast_nullable_to_non_nullable
              as bool,
      isDelivered: null == isDelivered
          ? _value.isDelivered
          : isDelivered // ignore: cast_nullable_to_non_nullable
              as bool,
      isEdited: null == isEdited
          ? _value.isEdited
          : isEdited // ignore: cast_nullable_to_non_nullable
              as bool,
      isDeleted: null == isDeleted
          ? _value.isDeleted
          : isDeleted // ignore: cast_nullable_to_non_nullable
              as bool,
      isPinned: null == isPinned
          ? _value.isPinned
          : isPinned // ignore: cast_nullable_to_non_nullable
              as bool,
      replyToId: freezed == replyToId
          ? _value.replyToId
          : replyToId // ignore: cast_nullable_to_non_nullable
              as String?,
      reactions: freezed == reactions
          ? _value._reactions
          : reactions // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      attachments: freezed == attachments
          ? _value._attachments
          : attachments // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$MessageImpl implements _Message {
  const _$MessageImpl(
      {required this.id,
      this.senderId,
      this.chatId,
      this.recipientId,
      required this.type,
      this.content = '',
      this.encryptedContent,
      final Map<String, dynamic>? metadata,
      @TimestampConverter() this.timestamp,
      this.isRead = false,
      this.isDelivered = false,
      this.isEdited = false,
      this.isDeleted = false,
      this.isPinned = false,
      this.replyToId,
      final List<String>? reactions,
      final Map<String, dynamic>? attachments})
      : _metadata = metadata,
        _reactions = reactions,
        _attachments = attachments;

  factory _$MessageImpl.fromJson(Map<String, dynamic> json) =>
      _$$MessageImplFromJson(json);

  @override
  final String id;
  @override
  final String? senderId;
  @override
  final String? chatId;
  @override
  final String? recipientId;
  @override
  final String type;
// 'text' | 'image' | 'video' | 'audio' | 'file'
  @override
  @JsonKey()
  final String content;
// Защита от null - default пустая строка
  @override
  final String? encryptedContent;
  final Map<String, dynamic>? _metadata;
  @override
  Map<String, dynamic>? get metadata {
    final value = _metadata;
    if (value == null) return null;
    if (_metadata is EqualUnmodifiableMapView) return _metadata;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  @TimestampConverter()
  final DateTime? timestamp;
  @override
  @JsonKey()
  final bool isRead;
  @override
  @JsonKey()
  final bool isDelivered;
  @override
  @JsonKey()
  final bool isEdited;
  @override
  @JsonKey()
  final bool isDeleted;
  @override
  @JsonKey()
  final bool isPinned;
  @override
  final String? replyToId;
  final List<String>? _reactions;
  @override
  List<String>? get reactions {
    final value = _reactions;
    if (value == null) return null;
    if (_reactions is EqualUnmodifiableListView) return _reactions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  final Map<String, dynamic>? _attachments;
  @override
  Map<String, dynamic>? get attachments {
    final value = _attachments;
    if (value == null) return null;
    if (_attachments is EqualUnmodifiableMapView) return _attachments;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  String toString() {
    return 'Message(id: $id, senderId: $senderId, chatId: $chatId, recipientId: $recipientId, type: $type, content: $content, encryptedContent: $encryptedContent, metadata: $metadata, timestamp: $timestamp, isRead: $isRead, isDelivered: $isDelivered, isEdited: $isEdited, isDeleted: $isDeleted, isPinned: $isPinned, replyToId: $replyToId, reactions: $reactions, attachments: $attachments)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MessageImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.senderId, senderId) ||
                other.senderId == senderId) &&
            (identical(other.chatId, chatId) || other.chatId == chatId) &&
            (identical(other.recipientId, recipientId) ||
                other.recipientId == recipientId) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.content, content) || other.content == content) &&
            (identical(other.encryptedContent, encryptedContent) ||
                other.encryptedContent == encryptedContent) &&
            const DeepCollectionEquality().equals(other._metadata, _metadata) &&
            (identical(other.timestamp, timestamp) ||
                other.timestamp == timestamp) &&
            (identical(other.isRead, isRead) || other.isRead == isRead) &&
            (identical(other.isDelivered, isDelivered) ||
                other.isDelivered == isDelivered) &&
            (identical(other.isEdited, isEdited) ||
                other.isEdited == isEdited) &&
            (identical(other.isDeleted, isDeleted) ||
                other.isDeleted == isDeleted) &&
            (identical(other.isPinned, isPinned) ||
                other.isPinned == isPinned) &&
            (identical(other.replyToId, replyToId) ||
                other.replyToId == replyToId) &&
            const DeepCollectionEquality()
                .equals(other._reactions, _reactions) &&
            const DeepCollectionEquality()
                .equals(other._attachments, _attachments));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      senderId,
      chatId,
      recipientId,
      type,
      content,
      encryptedContent,
      const DeepCollectionEquality().hash(_metadata),
      timestamp,
      isRead,
      isDelivered,
      isEdited,
      isDeleted,
      isPinned,
      replyToId,
      const DeepCollectionEquality().hash(_reactions),
      const DeepCollectionEquality().hash(_attachments));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$MessageImplCopyWith<_$MessageImpl> get copyWith =>
      __$$MessageImplCopyWithImpl<_$MessageImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MessageImplToJson(
      this,
    );
  }
}

abstract class _Message implements Message {
  const factory _Message(
      {required final String id,
      final String? senderId,
      final String? chatId,
      final String? recipientId,
      required final String type,
      final String content,
      final String? encryptedContent,
      final Map<String, dynamic>? metadata,
      @TimestampConverter() final DateTime? timestamp,
      final bool isRead,
      final bool isDelivered,
      final bool isEdited,
      final bool isDeleted,
      final bool isPinned,
      final String? replyToId,
      final List<String>? reactions,
      final Map<String, dynamic>? attachments}) = _$MessageImpl;

  factory _Message.fromJson(Map<String, dynamic> json) = _$MessageImpl.fromJson;

  @override
  String get id;
  @override
  String? get senderId;
  @override
  String? get chatId;
  @override
  String? get recipientId;
  @override
  String get type;
  @override // 'text' | 'image' | 'video' | 'audio' | 'file'
  String get content;
  @override // Защита от null - default пустая строка
  String? get encryptedContent;
  @override
  Map<String, dynamic>? get metadata;
  @override
  @TimestampConverter()
  DateTime? get timestamp;
  @override
  bool get isRead;
  @override
  bool get isDelivered;
  @override
  bool get isEdited;
  @override
  bool get isDeleted;
  @override
  bool get isPinned;
  @override
  String? get replyToId;
  @override
  List<String>? get reactions;
  @override
  Map<String, dynamic>? get attachments;
  @override
  @JsonKey(ignore: true)
  _$$MessageImplCopyWith<_$MessageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

MessageReaction _$MessageReactionFromJson(Map<String, dynamic> json) {
  return _MessageReaction.fromJson(json);
}

/// @nodoc
mixin _$MessageReaction {
  String get messageId => throw _privateConstructorUsedError;
  String get userId => throw _privateConstructorUsedError;
  String get emoji => throw _privateConstructorUsedError;
  DateTime? get timestamp => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $MessageReactionCopyWith<MessageReaction> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MessageReactionCopyWith<$Res> {
  factory $MessageReactionCopyWith(
          MessageReaction value, $Res Function(MessageReaction) then) =
      _$MessageReactionCopyWithImpl<$Res, MessageReaction>;
  @useResult
  $Res call(
      {String messageId, String userId, String emoji, DateTime? timestamp});
}

/// @nodoc
class _$MessageReactionCopyWithImpl<$Res, $Val extends MessageReaction>
    implements $MessageReactionCopyWith<$Res> {
  _$MessageReactionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? messageId = null,
    Object? userId = null,
    Object? emoji = null,
    Object? timestamp = freezed,
  }) {
    return _then(_value.copyWith(
      messageId: null == messageId
          ? _value.messageId
          : messageId // ignore: cast_nullable_to_non_nullable
              as String,
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      emoji: null == emoji
          ? _value.emoji
          : emoji // ignore: cast_nullable_to_non_nullable
              as String,
      timestamp: freezed == timestamp
          ? _value.timestamp
          : timestamp // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MessageReactionImplCopyWith<$Res>
    implements $MessageReactionCopyWith<$Res> {
  factory _$$MessageReactionImplCopyWith(_$MessageReactionImpl value,
          $Res Function(_$MessageReactionImpl) then) =
      __$$MessageReactionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String messageId, String userId, String emoji, DateTime? timestamp});
}

/// @nodoc
class __$$MessageReactionImplCopyWithImpl<$Res>
    extends _$MessageReactionCopyWithImpl<$Res, _$MessageReactionImpl>
    implements _$$MessageReactionImplCopyWith<$Res> {
  __$$MessageReactionImplCopyWithImpl(
      _$MessageReactionImpl _value, $Res Function(_$MessageReactionImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? messageId = null,
    Object? userId = null,
    Object? emoji = null,
    Object? timestamp = freezed,
  }) {
    return _then(_$MessageReactionImpl(
      messageId: null == messageId
          ? _value.messageId
          : messageId // ignore: cast_nullable_to_non_nullable
              as String,
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      emoji: null == emoji
          ? _value.emoji
          : emoji // ignore: cast_nullable_to_non_nullable
              as String,
      timestamp: freezed == timestamp
          ? _value.timestamp
          : timestamp // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$MessageReactionImpl implements _MessageReaction {
  const _$MessageReactionImpl(
      {required this.messageId,
      required this.userId,
      required this.emoji,
      this.timestamp});

  factory _$MessageReactionImpl.fromJson(Map<String, dynamic> json) =>
      _$$MessageReactionImplFromJson(json);

  @override
  final String messageId;
  @override
  final String userId;
  @override
  final String emoji;
  @override
  final DateTime? timestamp;

  @override
  String toString() {
    return 'MessageReaction(messageId: $messageId, userId: $userId, emoji: $emoji, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MessageReactionImpl &&
            (identical(other.messageId, messageId) ||
                other.messageId == messageId) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.emoji, emoji) || other.emoji == emoji) &&
            (identical(other.timestamp, timestamp) ||
                other.timestamp == timestamp));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode =>
      Object.hash(runtimeType, messageId, userId, emoji, timestamp);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$MessageReactionImplCopyWith<_$MessageReactionImpl> get copyWith =>
      __$$MessageReactionImplCopyWithImpl<_$MessageReactionImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MessageReactionImplToJson(
      this,
    );
  }
}

abstract class _MessageReaction implements MessageReaction {
  const factory _MessageReaction(
      {required final String messageId,
      required final String userId,
      required final String emoji,
      final DateTime? timestamp}) = _$MessageReactionImpl;

  factory _MessageReaction.fromJson(Map<String, dynamic> json) =
      _$MessageReactionImpl.fromJson;

  @override
  String get messageId;
  @override
  String get userId;
  @override
  String get emoji;
  @override
  DateTime? get timestamp;
  @override
  @JsonKey(ignore: true)
  _$$MessageReactionImplCopyWith<_$MessageReactionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

MessageReadStatus _$MessageReadStatusFromJson(Map<String, dynamic> json) {
  return _MessageReadStatus.fromJson(json);
}

/// @nodoc
mixin _$MessageReadStatus {
  String get messageId => throw _privateConstructorUsedError;
  String get userId => throw _privateConstructorUsedError;
  DateTime? get readAt => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $MessageReadStatusCopyWith<MessageReadStatus> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MessageReadStatusCopyWith<$Res> {
  factory $MessageReadStatusCopyWith(
          MessageReadStatus value, $Res Function(MessageReadStatus) then) =
      _$MessageReadStatusCopyWithImpl<$Res, MessageReadStatus>;
  @useResult
  $Res call({String messageId, String userId, DateTime? readAt});
}

/// @nodoc
class _$MessageReadStatusCopyWithImpl<$Res, $Val extends MessageReadStatus>
    implements $MessageReadStatusCopyWith<$Res> {
  _$MessageReadStatusCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? messageId = null,
    Object? userId = null,
    Object? readAt = freezed,
  }) {
    return _then(_value.copyWith(
      messageId: null == messageId
          ? _value.messageId
          : messageId // ignore: cast_nullable_to_non_nullable
              as String,
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      readAt: freezed == readAt
          ? _value.readAt
          : readAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MessageReadStatusImplCopyWith<$Res>
    implements $MessageReadStatusCopyWith<$Res> {
  factory _$$MessageReadStatusImplCopyWith(_$MessageReadStatusImpl value,
          $Res Function(_$MessageReadStatusImpl) then) =
      __$$MessageReadStatusImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String messageId, String userId, DateTime? readAt});
}

/// @nodoc
class __$$MessageReadStatusImplCopyWithImpl<$Res>
    extends _$MessageReadStatusCopyWithImpl<$Res, _$MessageReadStatusImpl>
    implements _$$MessageReadStatusImplCopyWith<$Res> {
  __$$MessageReadStatusImplCopyWithImpl(_$MessageReadStatusImpl _value,
      $Res Function(_$MessageReadStatusImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? messageId = null,
    Object? userId = null,
    Object? readAt = freezed,
  }) {
    return _then(_$MessageReadStatusImpl(
      messageId: null == messageId
          ? _value.messageId
          : messageId // ignore: cast_nullable_to_non_nullable
              as String,
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      readAt: freezed == readAt
          ? _value.readAt
          : readAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$MessageReadStatusImpl implements _MessageReadStatus {
  const _$MessageReadStatusImpl(
      {required this.messageId, required this.userId, this.readAt});

  factory _$MessageReadStatusImpl.fromJson(Map<String, dynamic> json) =>
      _$$MessageReadStatusImplFromJson(json);

  @override
  final String messageId;
  @override
  final String userId;
  @override
  final DateTime? readAt;

  @override
  String toString() {
    return 'MessageReadStatus(messageId: $messageId, userId: $userId, readAt: $readAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MessageReadStatusImpl &&
            (identical(other.messageId, messageId) ||
                other.messageId == messageId) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.readAt, readAt) || other.readAt == readAt));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, messageId, userId, readAt);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$MessageReadStatusImplCopyWith<_$MessageReadStatusImpl> get copyWith =>
      __$$MessageReadStatusImplCopyWithImpl<_$MessageReadStatusImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MessageReadStatusImplToJson(
      this,
    );
  }
}

abstract class _MessageReadStatus implements MessageReadStatus {
  const factory _MessageReadStatus(
      {required final String messageId,
      required final String userId,
      final DateTime? readAt}) = _$MessageReadStatusImpl;

  factory _MessageReadStatus.fromJson(Map<String, dynamic> json) =
      _$MessageReadStatusImpl.fromJson;

  @override
  String get messageId;
  @override
  String get userId;
  @override
  DateTime? get readAt;
  @override
  @JsonKey(ignore: true)
  _$$MessageReadStatusImplCopyWith<_$MessageReadStatusImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
