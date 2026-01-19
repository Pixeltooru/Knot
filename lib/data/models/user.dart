import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';
part 'user.g.dart';

@freezed
class User with _$User {
  const factory User({
    required int id,
    required String uniqueId,
    required String username,
    String? displayName,
    String? avatar,
    String? bio,
    String? region,
    String? publicE2EKey,
    DateTime? lastSeen,
    @Default(false) bool isOnline,
    @Default(false) bool isVerified,
    DateTime? createdAt,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) =>
      _$UserFromJson(json);
}

// UserProfile упрощен - без вложенного User объекта
@freezed
class UserProfile with _$UserProfile {
  const factory UserProfile({
    required int id,
    required String uniqueId,
    required String username,
    String? displayName,
    String? avatar,
    String? bio,
    String? region,
    String? publicE2EKey,
    DateTime? lastSeen,
    @Default(false) bool isOnline,
    @Default(false) bool isVerified,
    DateTime? createdAt,
    // Дополнительные поля профиля
    int? contactsCount,
    int? chatsCount,
    bool? isContact,
    String? subscriptionStatus,
  }) = _UserProfile;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    // Если есть вложенный user объект, распаковываем его
    final userData = json['user'] ?? json;
    
    return UserProfile(
      id: userData['id'] ?? userData['user_id'] ?? 0,
      uniqueId: userData['uniqueId'] ?? userData['unique_id'] ?? '',
      username: userData['username'] ?? userData['nickname'] ?? '',
      displayName: userData['displayName'] ?? userData['name'] ?? userData['display_name'] ?? userData['nickname'] ?? '',
      avatar: userData['avatar'],
      bio: userData['bio'],
      region: userData['region'] ?? 'OTHER',
      publicE2EKey: userData['publicE2EKey'] ?? userData['public_e2e_key'],
      lastSeen: userData['lastSeen'] ?? userData['last_seen'],
      isOnline: userData['isOnline'] ?? userData['is_online'] ?? userData['status'] == 'online',
      isVerified: userData['isVerified'] ?? userData['is_verified'] ?? false,
      createdAt: userData['createdAt'] ?? userData['created_at'],
      // Профильные поля из корня JSON
      contactsCount: json['contactsCount'] ?? json['contacts_count'],
      chatsCount: json['chatsCount'] ?? json['chats_count'],
      isContact: json['isContact'] ?? json['is_contact'],
      subscriptionStatus: json['subscriptionStatus'] ?? json['subscription_status'],
    );
  }
}

@freezed
class UserStatus with _$UserStatus {
  const factory UserStatus({
    required String userId,
    required bool isOnline,
    DateTime? lastSeen,
    String? customStatus,
  }) = _UserStatus;

  factory UserStatus.fromJson(Map<String, dynamic> json) =>
      _$UserStatusFromJson(json);
}
