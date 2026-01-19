import 'user_model.dart';

/// Модель контакта
class ContactModel {
  final String id;
  final UserModel user;
  final ContactStatus status;
  final DateTime addedAt;
  final DateTime? lastMessageAt;
  final bool isFavorite;
  final bool isBlocked;
  
  ContactModel({
    required this.id,
    required this.user,
    this.status = ContactStatus.accepted,
    required this.addedAt,
    this.lastMessageAt,
    this.isFavorite = false,
    this.isBlocked = false,
  });
  
  /// Создание из JSON
  factory ContactModel.fromJson(Map<String, dynamic> json) {
    return ContactModel(
      id: json['id']?.toString() ?? '',
      user: UserModel.fromJson(json['user'] ?? json),
      status: _parseStatus(json['status']),
      addedAt: json['added_at'] != null
          ? DateTime.parse(json['added_at'])
          : DateTime.now(),
      lastMessageAt: json['last_message_at'] != null
          ? DateTime.parse(json['last_message_at'])
          : null,
      isFavorite: json['is_favorite'] ?? false,
      isBlocked: json['is_blocked'] ?? false,
    );
  }
  
  /// Конвертация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user': user.toJson(),
      'status': status.name,
      'added_at': addedAt.toIso8601String(),
      'last_message_at': lastMessageAt?.toIso8601String(),
      'is_favorite': isFavorite,
      'is_blocked': isBlocked,
    };
  }
  
  /// Копирование с изменениями
  ContactModel copyWith({
    String? id,
    UserModel? user,
    ContactStatus? status,
    DateTime? addedAt,
    DateTime? lastMessageAt,
    bool? isFavorite,
    bool? isBlocked,
  }) {
    return ContactModel(
      id: id ?? this.id,
      user: user ?? this.user,
      status: status ?? this.status,
      addedAt: addedAt ?? this.addedAt,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      isFavorite: isFavorite ?? this.isFavorite,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }
  
  /// Парсинг статуса
  static ContactStatus _parseStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return ContactStatus.pending;
      case 'accepted':
        return ContactStatus.accepted;
      case 'rejected':
        return ContactStatus.rejected;
      default:
        return ContactStatus.accepted;
    }
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ContactModel && other.user.uniqueId == user.uniqueId;
  }
  
  @override
  int get hashCode => user.uniqueId.hashCode;
}

/// Статус контакта
enum ContactStatus {
  pending,
  accepted,
  rejected,
}
