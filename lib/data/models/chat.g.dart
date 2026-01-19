// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ChatImpl _$$ChatImplFromJson(Map<String, dynamic> json) => _$ChatImpl(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      type: json['type'] as String,
      ownerId: (json['ownerId'] as num?)?.toInt(),
      isPublic: json['isPublic'] as bool? ?? false,
      inviteCode: json['inviteCode'] as String?,
      slowModeSeconds: (json['slowModeSeconds'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      lastMessageText: json['lastMessageText'] as String?,
      lastMessageTime: json['lastMessageTime'] == null
          ? null
          : DateTime.parse(json['lastMessageTime'] as String),
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      avatarUrl: json['avatarUrl'] as String?,
    );

Map<String, dynamic> _$$ChatImplToJson(_$ChatImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'type': instance.type,
      'ownerId': instance.ownerId,
      'isPublic': instance.isPublic,
      'inviteCode': instance.inviteCode,
      'slowModeSeconds': instance.slowModeSeconds,
      'createdAt': instance.createdAt?.toIso8601String(),
      'lastMessageText': instance.lastMessageText,
      'lastMessageTime': instance.lastMessageTime?.toIso8601String(),
      'unreadCount': instance.unreadCount,
      'avatarUrl': instance.avatarUrl,
    };

_$ChatMemberImpl _$$ChatMemberImplFromJson(Map<String, dynamic> json) =>
    _$ChatMemberImpl(
      userId: (json['userId'] as num).toInt(),
      chatId: (json['chatId'] as num).toInt(),
      role: json['role'] as String,
      joinedAt: json['joinedAt'] == null
          ? null
          : DateTime.parse(json['joinedAt'] as String),
      username: json['username'] as String?,
      displayName: json['displayName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
    );

Map<String, dynamic> _$$ChatMemberImplToJson(_$ChatMemberImpl instance) =>
    <String, dynamic>{
      'userId': instance.userId,
      'chatId': instance.chatId,
      'role': instance.role,
      'joinedAt': instance.joinedAt?.toIso8601String(),
      'username': instance.username,
      'displayName': instance.displayName,
      'avatarUrl': instance.avatarUrl,
    };

_$ChatInviteImpl _$$ChatInviteImplFromJson(Map<String, dynamic> json) =>
    _$ChatInviteImpl(
      code: json['code'] as String,
      chatId: (json['chatId'] as num).toInt(),
      chatName: json['chatName'] as String?,
      chatType: json['chatType'] as String?,
      createdBy: (json['createdBy'] as num?)?.toInt(),
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.parse(json['expiresAt'] as String),
      maxUses: (json['maxUses'] as num?)?.toInt(),
      currentUses: (json['currentUses'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$$ChatInviteImplToJson(_$ChatInviteImpl instance) =>
    <String, dynamic>{
      'code': instance.code,
      'chatId': instance.chatId,
      'chatName': instance.chatName,
      'chatType': instance.chatType,
      'createdBy': instance.createdBy,
      'expiresAt': instance.expiresAt?.toIso8601String(),
      'maxUses': instance.maxUses,
      'currentUses': instance.currentUses,
    };
