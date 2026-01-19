/// Модели для работы с профилем пользователя
library;

class UserProfile {
  final String userId;
  final String? phone;
  final String? name;
  final String? bio;
  final String? avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool? isVerified;
  final String? status;

  UserProfile({
    required this.userId,
    this.phone,
    this.name,
    this.bio,
    this.avatarUrl,
    this.createdAt,
    this.updatedAt,
    this.isVerified,
    this.status,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['user_id'] as String? ?? json['unique_id'] as String? ?? '',
      phone: json['phone'] as String?,
      name: json['name'] as String?,
      bio: json['bio'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : null,
      isVerified: json['is_verified'] as bool?,
      status: json['status'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'phone': phone,
      'name': name,
      'bio': bio,
      'avatar_url': avatarUrl,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'is_verified': isVerified,
      'status': status,
    };
  }
}

class ProfileUpdateRequest {
  final String? name;
  final String? bio;
  final String? status;
  final String csrfToken;

  ProfileUpdateRequest({
    this.name,
    this.bio,
    this.status,
    required this.csrfToken,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'bio': bio,
      'status': status,
      'csrf_token': csrfToken,
    };
  }
}

class AvatarData {
  final String content; // base64 encoded
  final String mime; // image/webp или image/gif
  final int size;
  final bool isBinary;
  final DateTime? cachedAt;

  AvatarData({
    required this.content,
    required this.mime,
    required this.size,
    required this.isBinary,
    this.cachedAt,
  });

  factory AvatarData.fromJson(Map<String, dynamic> json) {
    return AvatarData(
      content: json['content'] as String? ?? '',
      mime: json['mime'] as String? ?? 'image/webp',
      size: json['size'] as int? ?? 0,
      isBinary: json['is_binary'] as bool? ?? true,
      cachedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'content': content,
      'mime': mime,
      'size': size,
      'is_binary': isBinary,
      'cached_at': cachedAt?.toIso8601String(),
    };
  }
}

class Contact {
  final String userId;
  final String? name;
  final String? phone;
  final String? avatarUrl;
  final bool? isVerified;
  final String? status;
  final DateTime? lastSeen;

  Contact({
    required this.userId,
    this.name,
    this.phone,
    this.avatarUrl,
    this.isVerified,
    this.status,
    this.lastSeen,
  });

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      userId: json['user_id'] as String? ?? json['unique_id'] as String? ?? '',
      name: json['name'] as String?,
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      isVerified: json['is_verified'] as bool?,
      status: json['status'] as String?,
      lastSeen: json['last_seen'] != null ? DateTime.parse(json['last_seen'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'name': name,
      'phone': phone,
      'avatar_url': avatarUrl,
      'is_verified': isVerified,
      'status': status,
      'last_seen': lastSeen?.toIso8601String(),
    };
  }
}

class ContactsResponse {
  final List<Contact> contacts;
  final int total;
  final int page;
  final int pageSize;

  ContactsResponse({
    required this.contacts,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  factory ContactsResponse.fromJson(Map<String, dynamic> json) {
    final contactsList = (json['contacts'] as List<dynamic>?)
        ?.map((e) => Contact.fromJson(e as Map<String, dynamic>))
        .toList() ?? [];
    
    return ContactsResponse(
      contacts: contactsList,
      total: json['total'] as int? ?? 0,
      page: json['page'] as int? ?? 1,
      pageSize: json['page_size'] as int? ?? 20,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contacts': contacts.map((c) => c.toJson()).toList(),
      'total': total,
      'page': page,
      'page_size': pageSize,
    };
  }
}
