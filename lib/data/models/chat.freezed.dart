// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

Chat _$ChatFromJson(Map<String, dynamic> json) {
  return _Chat.fromJson(json);
}

/// @nodoc
mixin _$Chat {
  int get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get type => throw _privateConstructorUsedError; // 'chat' | 'channel'
  int? get ownerId => throw _privateConstructorUsedError;
  bool get isPublic => throw _privateConstructorUsedError;
  String? get inviteCode => throw _privateConstructorUsedError;
  int get slowModeSeconds => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  String? get lastMessageText => throw _privateConstructorUsedError;
  DateTime? get lastMessageTime => throw _privateConstructorUsedError;
  int get unreadCount => throw _privateConstructorUsedError;
  String? get avatarUrl => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ChatCopyWith<Chat> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ChatCopyWith<$Res> {
  factory $ChatCopyWith(Chat value, $Res Function(Chat) then) =
      _$ChatCopyWithImpl<$Res, Chat>;
  @useResult
  $Res call(
      {int id,
      String name,
      String type,
      int? ownerId,
      bool isPublic,
      String? inviteCode,
      int slowModeSeconds,
      DateTime? createdAt,
      String? lastMessageText,
      DateTime? lastMessageTime,
      int unreadCount,
      String? avatarUrl});
}

/// @nodoc
class _$ChatCopyWithImpl<$Res, $Val extends Chat>
    implements $ChatCopyWith<$Res> {
  _$ChatCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? type = null,
    Object? ownerId = freezed,
    Object? isPublic = null,
    Object? inviteCode = freezed,
    Object? slowModeSeconds = null,
    Object? createdAt = freezed,
    Object? lastMessageText = freezed,
    Object? lastMessageTime = freezed,
    Object? unreadCount = null,
    Object? avatarUrl = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      ownerId: freezed == ownerId
          ? _value.ownerId
          : ownerId // ignore: cast_nullable_to_non_nullable
              as int?,
      isPublic: null == isPublic
          ? _value.isPublic
          : isPublic // ignore: cast_nullable_to_non_nullable
              as bool,
      inviteCode: freezed == inviteCode
          ? _value.inviteCode
          : inviteCode // ignore: cast_nullable_to_non_nullable
              as String?,
      slowModeSeconds: null == slowModeSeconds
          ? _value.slowModeSeconds
          : slowModeSeconds // ignore: cast_nullable_to_non_nullable
              as int,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      lastMessageText: freezed == lastMessageText
          ? _value.lastMessageText
          : lastMessageText // ignore: cast_nullable_to_non_nullable
              as String?,
      lastMessageTime: freezed == lastMessageTime
          ? _value.lastMessageTime
          : lastMessageTime // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      unreadCount: null == unreadCount
          ? _value.unreadCount
          : unreadCount // ignore: cast_nullable_to_non_nullable
              as int,
      avatarUrl: freezed == avatarUrl
          ? _value.avatarUrl
          : avatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ChatImplCopyWith<$Res> implements $ChatCopyWith<$Res> {
  factory _$$ChatImplCopyWith(
          _$ChatImpl value, $Res Function(_$ChatImpl) then) =
      __$$ChatImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int id,
      String name,
      String type,
      int? ownerId,
      bool isPublic,
      String? inviteCode,
      int slowModeSeconds,
      DateTime? createdAt,
      String? lastMessageText,
      DateTime? lastMessageTime,
      int unreadCount,
      String? avatarUrl});
}

/// @nodoc
class __$$ChatImplCopyWithImpl<$Res>
    extends _$ChatCopyWithImpl<$Res, _$ChatImpl>
    implements _$$ChatImplCopyWith<$Res> {
  __$$ChatImplCopyWithImpl(_$ChatImpl _value, $Res Function(_$ChatImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? type = null,
    Object? ownerId = freezed,
    Object? isPublic = null,
    Object? inviteCode = freezed,
    Object? slowModeSeconds = null,
    Object? createdAt = freezed,
    Object? lastMessageText = freezed,
    Object? lastMessageTime = freezed,
    Object? unreadCount = null,
    Object? avatarUrl = freezed,
  }) {
    return _then(_$ChatImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      ownerId: freezed == ownerId
          ? _value.ownerId
          : ownerId // ignore: cast_nullable_to_non_nullable
              as int?,
      isPublic: null == isPublic
          ? _value.isPublic
          : isPublic // ignore: cast_nullable_to_non_nullable
              as bool,
      inviteCode: freezed == inviteCode
          ? _value.inviteCode
          : inviteCode // ignore: cast_nullable_to_non_nullable
              as String?,
      slowModeSeconds: null == slowModeSeconds
          ? _value.slowModeSeconds
          : slowModeSeconds // ignore: cast_nullable_to_non_nullable
              as int,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      lastMessageText: freezed == lastMessageText
          ? _value.lastMessageText
          : lastMessageText // ignore: cast_nullable_to_non_nullable
              as String?,
      lastMessageTime: freezed == lastMessageTime
          ? _value.lastMessageTime
          : lastMessageTime // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      unreadCount: null == unreadCount
          ? _value.unreadCount
          : unreadCount // ignore: cast_nullable_to_non_nullable
              as int,
      avatarUrl: freezed == avatarUrl
          ? _value.avatarUrl
          : avatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ChatImpl implements _Chat {
  const _$ChatImpl(
      {required this.id,
      required this.name,
      required this.type,
      this.ownerId,
      this.isPublic = false,
      this.inviteCode,
      this.slowModeSeconds = 0,
      this.createdAt,
      this.lastMessageText,
      this.lastMessageTime,
      this.unreadCount = 0,
      this.avatarUrl});

  factory _$ChatImpl.fromJson(Map<String, dynamic> json) =>
      _$$ChatImplFromJson(json);

  @override
  final int id;
  @override
  final String name;
  @override
  final String type;
// 'chat' | 'channel'
  @override
  final int? ownerId;
  @override
  @JsonKey()
  final bool isPublic;
  @override
  final String? inviteCode;
  @override
  @JsonKey()
  final int slowModeSeconds;
  @override
  final DateTime? createdAt;
  @override
  final String? lastMessageText;
  @override
  final DateTime? lastMessageTime;
  @override
  @JsonKey()
  final int unreadCount;
  @override
  final String? avatarUrl;

  @override
  String toString() {
    return 'Chat(id: $id, name: $name, type: $type, ownerId: $ownerId, isPublic: $isPublic, inviteCode: $inviteCode, slowModeSeconds: $slowModeSeconds, createdAt: $createdAt, lastMessageText: $lastMessageText, lastMessageTime: $lastMessageTime, unreadCount: $unreadCount, avatarUrl: $avatarUrl)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ChatImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.ownerId, ownerId) || other.ownerId == ownerId) &&
            (identical(other.isPublic, isPublic) ||
                other.isPublic == isPublic) &&
            (identical(other.inviteCode, inviteCode) ||
                other.inviteCode == inviteCode) &&
            (identical(other.slowModeSeconds, slowModeSeconds) ||
                other.slowModeSeconds == slowModeSeconds) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.lastMessageText, lastMessageText) ||
                other.lastMessageText == lastMessageText) &&
            (identical(other.lastMessageTime, lastMessageTime) ||
                other.lastMessageTime == lastMessageTime) &&
            (identical(other.unreadCount, unreadCount) ||
                other.unreadCount == unreadCount) &&
            (identical(other.avatarUrl, avatarUrl) ||
                other.avatarUrl == avatarUrl));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      name,
      type,
      ownerId,
      isPublic,
      inviteCode,
      slowModeSeconds,
      createdAt,
      lastMessageText,
      lastMessageTime,
      unreadCount,
      avatarUrl);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ChatImplCopyWith<_$ChatImpl> get copyWith =>
      __$$ChatImplCopyWithImpl<_$ChatImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ChatImplToJson(
      this,
    );
  }
}

abstract class _Chat implements Chat {
  const factory _Chat(
      {required final int id,
      required final String name,
      required final String type,
      final int? ownerId,
      final bool isPublic,
      final String? inviteCode,
      final int slowModeSeconds,
      final DateTime? createdAt,
      final String? lastMessageText,
      final DateTime? lastMessageTime,
      final int unreadCount,
      final String? avatarUrl}) = _$ChatImpl;

  factory _Chat.fromJson(Map<String, dynamic> json) = _$ChatImpl.fromJson;

  @override
  int get id;
  @override
  String get name;
  @override
  String get type;
  @override // 'chat' | 'channel'
  int? get ownerId;
  @override
  bool get isPublic;
  @override
  String? get inviteCode;
  @override
  int get slowModeSeconds;
  @override
  DateTime? get createdAt;
  @override
  String? get lastMessageText;
  @override
  DateTime? get lastMessageTime;
  @override
  int get unreadCount;
  @override
  String? get avatarUrl;
  @override
  @JsonKey(ignore: true)
  _$$ChatImplCopyWith<_$ChatImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ChatMember _$ChatMemberFromJson(Map<String, dynamic> json) {
  return _ChatMember.fromJson(json);
}

/// @nodoc
mixin _$ChatMember {
  int get userId => throw _privateConstructorUsedError;
  int get chatId => throw _privateConstructorUsedError;
  String get role =>
      throw _privateConstructorUsedError; // 'owner' | 'admin' | 'member'
  DateTime? get joinedAt => throw _privateConstructorUsedError;
  String? get username => throw _privateConstructorUsedError;
  String? get displayName => throw _privateConstructorUsedError;
  String? get avatarUrl => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ChatMemberCopyWith<ChatMember> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ChatMemberCopyWith<$Res> {
  factory $ChatMemberCopyWith(
          ChatMember value, $Res Function(ChatMember) then) =
      _$ChatMemberCopyWithImpl<$Res, ChatMember>;
  @useResult
  $Res call(
      {int userId,
      int chatId,
      String role,
      DateTime? joinedAt,
      String? username,
      String? displayName,
      String? avatarUrl});
}

/// @nodoc
class _$ChatMemberCopyWithImpl<$Res, $Val extends ChatMember>
    implements $ChatMemberCopyWith<$Res> {
  _$ChatMemberCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? chatId = null,
    Object? role = null,
    Object? joinedAt = freezed,
    Object? username = freezed,
    Object? displayName = freezed,
    Object? avatarUrl = freezed,
  }) {
    return _then(_value.copyWith(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as int,
      chatId: null == chatId
          ? _value.chatId
          : chatId // ignore: cast_nullable_to_non_nullable
              as int,
      role: null == role
          ? _value.role
          : role // ignore: cast_nullable_to_non_nullable
              as String,
      joinedAt: freezed == joinedAt
          ? _value.joinedAt
          : joinedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      username: freezed == username
          ? _value.username
          : username // ignore: cast_nullable_to_non_nullable
              as String?,
      displayName: freezed == displayName
          ? _value.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String?,
      avatarUrl: freezed == avatarUrl
          ? _value.avatarUrl
          : avatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ChatMemberImplCopyWith<$Res>
    implements $ChatMemberCopyWith<$Res> {
  factory _$$ChatMemberImplCopyWith(
          _$ChatMemberImpl value, $Res Function(_$ChatMemberImpl) then) =
      __$$ChatMemberImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int userId,
      int chatId,
      String role,
      DateTime? joinedAt,
      String? username,
      String? displayName,
      String? avatarUrl});
}

/// @nodoc
class __$$ChatMemberImplCopyWithImpl<$Res>
    extends _$ChatMemberCopyWithImpl<$Res, _$ChatMemberImpl>
    implements _$$ChatMemberImplCopyWith<$Res> {
  __$$ChatMemberImplCopyWithImpl(
      _$ChatMemberImpl _value, $Res Function(_$ChatMemberImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? chatId = null,
    Object? role = null,
    Object? joinedAt = freezed,
    Object? username = freezed,
    Object? displayName = freezed,
    Object? avatarUrl = freezed,
  }) {
    return _then(_$ChatMemberImpl(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as int,
      chatId: null == chatId
          ? _value.chatId
          : chatId // ignore: cast_nullable_to_non_nullable
              as int,
      role: null == role
          ? _value.role
          : role // ignore: cast_nullable_to_non_nullable
              as String,
      joinedAt: freezed == joinedAt
          ? _value.joinedAt
          : joinedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      username: freezed == username
          ? _value.username
          : username // ignore: cast_nullable_to_non_nullable
              as String?,
      displayName: freezed == displayName
          ? _value.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String?,
      avatarUrl: freezed == avatarUrl
          ? _value.avatarUrl
          : avatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ChatMemberImpl implements _ChatMember {
  const _$ChatMemberImpl(
      {required this.userId,
      required this.chatId,
      required this.role,
      this.joinedAt,
      this.username,
      this.displayName,
      this.avatarUrl});

  factory _$ChatMemberImpl.fromJson(Map<String, dynamic> json) =>
      _$$ChatMemberImplFromJson(json);

  @override
  final int userId;
  @override
  final int chatId;
  @override
  final String role;
// 'owner' | 'admin' | 'member'
  @override
  final DateTime? joinedAt;
  @override
  final String? username;
  @override
  final String? displayName;
  @override
  final String? avatarUrl;

  @override
  String toString() {
    return 'ChatMember(userId: $userId, chatId: $chatId, role: $role, joinedAt: $joinedAt, username: $username, displayName: $displayName, avatarUrl: $avatarUrl)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ChatMemberImpl &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.chatId, chatId) || other.chatId == chatId) &&
            (identical(other.role, role) || other.role == role) &&
            (identical(other.joinedAt, joinedAt) ||
                other.joinedAt == joinedAt) &&
            (identical(other.username, username) ||
                other.username == username) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.avatarUrl, avatarUrl) ||
                other.avatarUrl == avatarUrl));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, userId, chatId, role, joinedAt,
      username, displayName, avatarUrl);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ChatMemberImplCopyWith<_$ChatMemberImpl> get copyWith =>
      __$$ChatMemberImplCopyWithImpl<_$ChatMemberImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ChatMemberImplToJson(
      this,
    );
  }
}

abstract class _ChatMember implements ChatMember {
  const factory _ChatMember(
      {required final int userId,
      required final int chatId,
      required final String role,
      final DateTime? joinedAt,
      final String? username,
      final String? displayName,
      final String? avatarUrl}) = _$ChatMemberImpl;

  factory _ChatMember.fromJson(Map<String, dynamic> json) =
      _$ChatMemberImpl.fromJson;

  @override
  int get userId;
  @override
  int get chatId;
  @override
  String get role;
  @override // 'owner' | 'admin' | 'member'
  DateTime? get joinedAt;
  @override
  String? get username;
  @override
  String? get displayName;
  @override
  String? get avatarUrl;
  @override
  @JsonKey(ignore: true)
  _$$ChatMemberImplCopyWith<_$ChatMemberImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ChatInvite _$ChatInviteFromJson(Map<String, dynamic> json) {
  return _ChatInvite.fromJson(json);
}

/// @nodoc
mixin _$ChatInvite {
  String get code => throw _privateConstructorUsedError;
  int get chatId => throw _privateConstructorUsedError;
  String? get chatName => throw _privateConstructorUsedError;
  String? get chatType => throw _privateConstructorUsedError;
  int? get createdBy => throw _privateConstructorUsedError;
  DateTime? get expiresAt => throw _privateConstructorUsedError;
  int? get maxUses => throw _privateConstructorUsedError;
  int get currentUses => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ChatInviteCopyWith<ChatInvite> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ChatInviteCopyWith<$Res> {
  factory $ChatInviteCopyWith(
          ChatInvite value, $Res Function(ChatInvite) then) =
      _$ChatInviteCopyWithImpl<$Res, ChatInvite>;
  @useResult
  $Res call(
      {String code,
      int chatId,
      String? chatName,
      String? chatType,
      int? createdBy,
      DateTime? expiresAt,
      int? maxUses,
      int currentUses});
}

/// @nodoc
class _$ChatInviteCopyWithImpl<$Res, $Val extends ChatInvite>
    implements $ChatInviteCopyWith<$Res> {
  _$ChatInviteCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? chatId = null,
    Object? chatName = freezed,
    Object? chatType = freezed,
    Object? createdBy = freezed,
    Object? expiresAt = freezed,
    Object? maxUses = freezed,
    Object? currentUses = null,
  }) {
    return _then(_value.copyWith(
      code: null == code
          ? _value.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      chatId: null == chatId
          ? _value.chatId
          : chatId // ignore: cast_nullable_to_non_nullable
              as int,
      chatName: freezed == chatName
          ? _value.chatName
          : chatName // ignore: cast_nullable_to_non_nullable
              as String?,
      chatType: freezed == chatType
          ? _value.chatType
          : chatType // ignore: cast_nullable_to_non_nullable
              as String?,
      createdBy: freezed == createdBy
          ? _value.createdBy
          : createdBy // ignore: cast_nullable_to_non_nullable
              as int?,
      expiresAt: freezed == expiresAt
          ? _value.expiresAt
          : expiresAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      maxUses: freezed == maxUses
          ? _value.maxUses
          : maxUses // ignore: cast_nullable_to_non_nullable
              as int?,
      currentUses: null == currentUses
          ? _value.currentUses
          : currentUses // ignore: cast_nullable_to_non_nullable
              as int,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ChatInviteImplCopyWith<$Res>
    implements $ChatInviteCopyWith<$Res> {
  factory _$$ChatInviteImplCopyWith(
          _$ChatInviteImpl value, $Res Function(_$ChatInviteImpl) then) =
      __$$ChatInviteImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String code,
      int chatId,
      String? chatName,
      String? chatType,
      int? createdBy,
      DateTime? expiresAt,
      int? maxUses,
      int currentUses});
}

/// @nodoc
class __$$ChatInviteImplCopyWithImpl<$Res>
    extends _$ChatInviteCopyWithImpl<$Res, _$ChatInviteImpl>
    implements _$$ChatInviteImplCopyWith<$Res> {
  __$$ChatInviteImplCopyWithImpl(
      _$ChatInviteImpl _value, $Res Function(_$ChatInviteImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? chatId = null,
    Object? chatName = freezed,
    Object? chatType = freezed,
    Object? createdBy = freezed,
    Object? expiresAt = freezed,
    Object? maxUses = freezed,
    Object? currentUses = null,
  }) {
    return _then(_$ChatInviteImpl(
      code: null == code
          ? _value.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      chatId: null == chatId
          ? _value.chatId
          : chatId // ignore: cast_nullable_to_non_nullable
              as int,
      chatName: freezed == chatName
          ? _value.chatName
          : chatName // ignore: cast_nullable_to_non_nullable
              as String?,
      chatType: freezed == chatType
          ? _value.chatType
          : chatType // ignore: cast_nullable_to_non_nullable
              as String?,
      createdBy: freezed == createdBy
          ? _value.createdBy
          : createdBy // ignore: cast_nullable_to_non_nullable
              as int?,
      expiresAt: freezed == expiresAt
          ? _value.expiresAt
          : expiresAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      maxUses: freezed == maxUses
          ? _value.maxUses
          : maxUses // ignore: cast_nullable_to_non_nullable
              as int?,
      currentUses: null == currentUses
          ? _value.currentUses
          : currentUses // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ChatInviteImpl implements _ChatInvite {
  const _$ChatInviteImpl(
      {required this.code,
      required this.chatId,
      this.chatName,
      this.chatType,
      this.createdBy,
      this.expiresAt,
      this.maxUses,
      this.currentUses = 0});

  factory _$ChatInviteImpl.fromJson(Map<String, dynamic> json) =>
      _$$ChatInviteImplFromJson(json);

  @override
  final String code;
  @override
  final int chatId;
  @override
  final String? chatName;
  @override
  final String? chatType;
  @override
  final int? createdBy;
  @override
  final DateTime? expiresAt;
  @override
  final int? maxUses;
  @override
  @JsonKey()
  final int currentUses;

  @override
  String toString() {
    return 'ChatInvite(code: $code, chatId: $chatId, chatName: $chatName, chatType: $chatType, createdBy: $createdBy, expiresAt: $expiresAt, maxUses: $maxUses, currentUses: $currentUses)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ChatInviteImpl &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.chatId, chatId) || other.chatId == chatId) &&
            (identical(other.chatName, chatName) ||
                other.chatName == chatName) &&
            (identical(other.chatType, chatType) ||
                other.chatType == chatType) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt) &&
            (identical(other.maxUses, maxUses) || other.maxUses == maxUses) &&
            (identical(other.currentUses, currentUses) ||
                other.currentUses == currentUses));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, code, chatId, chatName, chatType,
      createdBy, expiresAt, maxUses, currentUses);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ChatInviteImplCopyWith<_$ChatInviteImpl> get copyWith =>
      __$$ChatInviteImplCopyWithImpl<_$ChatInviteImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ChatInviteImplToJson(
      this,
    );
  }
}

abstract class _ChatInvite implements ChatInvite {
  const factory _ChatInvite(
      {required final String code,
      required final int chatId,
      final String? chatName,
      final String? chatType,
      final int? createdBy,
      final DateTime? expiresAt,
      final int? maxUses,
      final int currentUses}) = _$ChatInviteImpl;

  factory _ChatInvite.fromJson(Map<String, dynamic> json) =
      _$ChatInviteImpl.fromJson;

  @override
  String get code;
  @override
  int get chatId;
  @override
  String? get chatName;
  @override
  String? get chatType;
  @override
  int? get createdBy;
  @override
  DateTime? get expiresAt;
  @override
  int? get maxUses;
  @override
  int get currentUses;
  @override
  @JsonKey(ignore: true)
  _$$ChatInviteImplCopyWith<_$ChatInviteImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
