import '../../core/constants/app_constants.dart';
import 'message_model.dart';
import 'user_model.dart';

/// Модель чата
class ChatModel {
  final String id;
  final String? name;
  final ChatType type;
  final String? avatarUrl;
  final String ownerId;
  final List<ChatMemberModel> members;
  final MessageModel? lastMessage;
  final int unreadCount;
  final bool isMuted;
  final bool isPinned;
  final bool isPublic;
  final String? inviteCode;
  final int slowModeSeconds;
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  ChatModel({
    required this.id,
    this.name,
    required this.type,
    this.avatarUrl,
    required this.ownerId,
    this.members = const [],
    this.lastMessage,
    this.unreadCount = 0,
    this.isMuted = false,
    this.isPinned = false,
    this.isPublic = false,
    this.inviteCode,
    this.slowModeSeconds = 0,
    required this.createdAt,
    this.updatedAt,
  });
  
  /// Создание из JSON
  factory ChatModel.fromJson(Map<String, dynamic> json) {
    return ChatModel(
      id: json['id']?.toString() ?? json['chat_id']?.toString() ?? '',
      name: json['name'],
      type: _parseType(json['type']),
      avatarUrl: json['avatar_url'],
      ownerId: json['owner_id']?.toString() ?? '',
      members: json['members'] != null
          ? (json['members'] as List)
              .map((m) => ChatMemberModel.fromJson(m))
              .toList()
          : [],
      lastMessage: json['last_message'] != null
          ? MessageModel.fromJson(json['last_message'])
          : null,
      unreadCount: json['unread_count'] ?? 0,
      isMuted: json['is_muted'] ?? false,
      isPinned: json['is_pinned'] ?? false,
      isPublic: json['is_public'] ?? false,
      inviteCode: json['invite_code'],
      slowModeSeconds: json['slow_mode_seconds'] ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
    );
  }
  
  /// Конвертация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'avatar_url': avatarUrl,
      'owner_id': ownerId,
      'members': members.map((m) => m.toJson()).toList(),
      'last_message': lastMessage?.toJson(),
      'unread_count': unreadCount,
      'is_muted': isMuted,
      'is_pinned': isPinned,
      'is_public': isPublic,
      'invite_code': inviteCode,
      'slow_mode_seconds': slowModeSeconds,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
  
  /// Копирование с изменениями
  ChatModel copyWith({
    String? id,
    String? name,
    ChatType? type,
    String? avatarUrl,
    String? ownerId,
    List<ChatMemberModel>? members,
    MessageModel? lastMessage,
    int? unreadCount,
    bool? isMuted,
    bool? isPinned,
    bool? isPublic,
    String? inviteCode,
    int? slowModeSeconds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ChatModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      ownerId: ownerId ?? this.ownerId,
      members: members ?? this.members,
      lastMessage: lastMessage ?? this.lastMessage,
      unreadCount: unreadCount ?? this.unreadCount,
      isMuted: isMuted ?? this.isMuted,
      isPinned: isPinned ?? this.isPinned,
      isPublic: isPublic ?? this.isPublic,
      inviteCode: inviteCode ?? this.inviteCode,
      slowModeSeconds: slowModeSeconds ?? this.slowModeSeconds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
  
  /// Отображаемое имя (для приватных чатов берем имя собеседника)
  String displayName(String myUserId) {
    if (type == ChatType.private && members.length == 2) {
      final otherMember = members.firstWhere(
        (m) => m.userId != myUserId,
        orElse: () => members.first,
      );
      return otherMember.user?.displayName ?? name ?? 'Неизвестный';
    }
    return name ?? 'Чат';
  }
  
  /// Парсинг типа
  static ChatType _parseType(String? type) {
    switch (type?.toLowerCase()) {
      case 'private':
      case 'chat':
        return ChatType.private;
      case 'group':
        return ChatType.group;
      case 'channel':
        return ChatType.channel;
      default:
        return ChatType.private;
    }
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatModel && other.id == id;
  }
  
  @override
  int get hashCode => id.hashCode;
}

/// Модель участника чата
class ChatMemberModel {
  final String id;
  final String chatId;
  final String userId;
  final UserModel? user;
  final ChatRole role;
  final DateTime joinedAt;
  final DateTime? lastReadAt;
  
  ChatMemberModel({
    required this.id,
    required this.chatId,
    required this.userId,
    this.user,
    this.role = ChatRole.member,
    required this.joinedAt,
    this.lastReadAt,
  });
  
  factory ChatMemberModel.fromJson(Map<String, dynamic> json) {
    return ChatMemberModel(
      id: json['id']?.toString() ?? '',
      chatId: json['chat_id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      user: json['user'] != null ? UserModel.fromJson(json['user']) : null,
      role: _parseRole(json['role']),
      joinedAt: json['joined_at'] != null
          ? DateTime.parse(json['joined_at'])
          : DateTime.now(),
      lastReadAt: json['last_read_at'] != null
          ? DateTime.parse(json['last_read_at'])
          : null,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chat_id': chatId,
      'user_id': userId,
      'user': user?.toJson(),
      'role': role.name,
      'joined_at': joinedAt.toIso8601String(),
      'last_read_at': lastReadAt?.toIso8601String(),
    };
  }
  
  static ChatRole _parseRole(String? role) {
    switch (role?.toLowerCase()) {
      case 'owner':
        return ChatRole.owner;
      case 'admin':
        return ChatRole.admin;
      default:
        return ChatRole.member;
    }
  }
}
