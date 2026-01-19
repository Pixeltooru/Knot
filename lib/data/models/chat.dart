import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat.freezed.dart';
part 'chat.g.dart';

@freezed
class Chat with _$Chat {
  const factory Chat({
    required int id,
    required String name,
    required String type, // 'chat' | 'channel'
    int? ownerId,
    @Default(false) bool isPublic,
    String? inviteCode,
    @Default(0) int slowModeSeconds,
    DateTime? createdAt,
    String? lastMessageText,
    DateTime? lastMessageTime,
    @Default(0) int unreadCount,
    String? avatarUrl,
  }) = _Chat;

  factory Chat.fromJson(Map<String, dynamic> json) => _$ChatFromJson(json);
}

@freezed
class ChatMember with _$ChatMember {
  const factory ChatMember({
    required int userId,
    required int chatId,
    required String role, // 'owner' | 'admin' | 'member'
    DateTime? joinedAt,
    String? username,
    String? displayName,
    String? avatarUrl,
  }) = _ChatMember;

  factory ChatMember.fromJson(Map<String, dynamic> json) =>
      _$ChatMemberFromJson(json);
}

@freezed
class ChatInvite with _$ChatInvite {
  const factory ChatInvite({
    required String code,
    required int chatId,
    String? chatName,
    String? chatType,
    int? createdBy,
    DateTime? expiresAt,
    int? maxUses,
    @Default(0) int currentUses,
  }) = _ChatInvite;

  factory ChatInvite.fromJson(Map<String, dynamic> json) =>
      _$ChatInviteFromJson(json);
}
