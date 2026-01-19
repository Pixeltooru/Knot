import '../../core/constants/app_constants.dart';

/// Модель пользователя
class UserModel {
  final int id;
  final String uniqueId; // 8-значный ID
  final String? phone;
  final String name;
  final String nickname;
  final String? username;
  final String? bio;
  final String? avatarUrl;
  final String? publicE2EKey;

  final String? region;
  final UserStatus status;
  final DateTime? lastActivity;
  final DateTime? createdAt;
  
  UserModel({
    required this.id,
    required this.uniqueId,
    this.phone,
    required this.name,
    required this.nickname,
    this.username,
    this.bio,
    this.avatarUrl,
    this.publicE2EKey,
    this.region,
    this.status = UserStatus.offline,
    this.lastActivity,
    this.createdAt,
  });
  
  /// Создание из JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? 0,
      uniqueId: json['unique_id']?.toString() ?? '',
      phone: json['phone'],
      name: json['name'] ?? '',
      nickname: json['nickname'] ?? '',
      username: json['username'],
      bio: json['bio'],
      avatarUrl: json['avatar_url'],
      publicE2EKey: json['public_e2e_key'],
      region: json['region'],
      status: _parseStatus(json['status']),
      lastActivity: json['last_activity'] != null 
          ? DateTime.parse(json['last_activity']) 
          : null,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : null,
    );
  }
  
  /// Конвертация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'unique_id': uniqueId,
      'phone': phone,
      'name': name,
      'nickname': nickname,
      'username': username,
      'bio': bio,
      'avatar_url': avatarUrl,
      'public_e2e_key': publicE2EKey,
      'region': region,
      'status': status.name,
      'last_activity': lastActivity?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
    };
  }
  
  /// Копирование с изменениями
  UserModel copyWith({
    int? id,
    String? uniqueId,
    String? phone,
    String? name,
    String? nickname,
    String? username,
    String? bio,
    String? avatarUrl,
    String? publicE2EKey,
    String? region,
    UserStatus? status,
    DateTime? lastActivity,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      uniqueId: uniqueId ?? this.uniqueId,
      phone: phone ?? this.phone,
      name: name ?? this.name,
      nickname: nickname ?? this.nickname,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      publicE2EKey: publicE2EKey ?? this.publicE2EKey,
      region: region ?? this.region,
      status: status ?? this.status,
      lastActivity: lastActivity ?? this.lastActivity,
      createdAt: createdAt ?? this.createdAt,
    );
  }
  
  /// Отображаемое имя
  String get displayName => name.isNotEmpty ? name : nickname;
  
  /// Онлайн ли пользователь
  bool get isOnline => status == UserStatus.online;
  
  /// Парсинг статуса
  static UserStatus _parseStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'online':
        return UserStatus.online;
      case 'away':
        return UserStatus.away;
      case 'busy':
        return UserStatus.busy;
      default:
        return UserStatus.offline;
    }
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.uniqueId == uniqueId;
  }
  
  @override
  int get hashCode => uniqueId.hashCode;
  
  @override
  String toString() => 'UserModel($uniqueId, $displayName, $status)';
}
