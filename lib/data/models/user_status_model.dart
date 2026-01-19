/// Модель статуса пользователя
enum UserStatus {
  online,    // В сети
  away,      // Отошел
  dnd,       // Не беспокоить
  invisible, // Невидимый
  offline,   // Не в сети
}

/// Расширение для работы со статусами
extension UserStatusExtension on UserStatus {
  String get displayName {
    switch (this) {
      case UserStatus.online:
        return 'В сети';
      case UserStatus.away:
        return 'Отошел';
      case UserStatus.dnd:
        return 'Не беспокоить';
      case UserStatus.invisible:
        return 'Невидимый';
      case UserStatus.offline:
        return 'Не в сети';
    }
  }

  String get serverValue {
    return name; // online, away, dnd, invisible, offline
  }

  static UserStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'online':
        return UserStatus.online;
      case 'away':
        return UserStatus.away;
      case 'dnd':
        return UserStatus.dnd;
      case 'invisible':
        return UserStatus.invisible;
      case 'offline':
      default:
        return UserStatus.offline;
    }
  }
}

/// Модель полной информации о статусе пользователя
class UserStatusInfo {
  final String userId;
  final UserStatus status;
  final String? customText;
  final DateTime? lastSeen;
  final bool isTyping;

  UserStatusInfo({
    required this.userId,
    this.status = UserStatus.offline,
    this.customText,
    this.lastSeen,
    this.isTyping = false,
  });

  UserStatusInfo copyWith({
    String? userId,
    UserStatus? status,
    String? customText,
    DateTime? lastSeen,
    bool? isTyping,
  }) {
    return UserStatusInfo(
      userId: userId ?? this.userId,
      status: status ?? this.status,
      customText: customText ?? this.customText,
      lastSeen: lastSeen ?? this.lastSeen,
      isTyping: isTyping ?? this.isTyping,
    );
  }

  /// Текст для отображения
  String get displayText {
    if (isTyping) return 'печатает...';
    if (customText != null && customText!.isNotEmpty) return customText!;
    if (status == UserStatus.offline && lastSeen != null) {
      return 'был(а) в сети ${_formatLastSeen(lastSeen!)}';
    }
    return status.displayName;
  }

  String _formatLastSeen(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'только что';
    if (difference.inMinutes < 60) return '${difference.inMinutes} мин назад';
    if (difference.inHours < 24) return '${difference.inHours} ч назад';
    if (difference.inDays == 1) return 'вчера';
    if (difference.inDays < 7) return '${difference.inDays} дн назад';
    
    return '${dateTime.day}.${dateTime.month}.${dateTime.year}';
  }
}
