import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/contact_model.dart';
import '../../core/utils/logger.dart';
import 'cached_avatar_image.dart';

/// 🎨 Улучшенный элемент контакта с красивым дизайном
/// 
/// Особенности:
/// - Кешированный аватар с загрузкой в фоне
/// - Индикатор онлайна
/// - Последнее сообщение и время
/// - Красивые анимации
/// - Поддержка темной темы
class EnhancedContactListItem extends ConsumerWidget {
  final ContactModel contact;
  final VoidCallback onTap;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final bool isOnline;
  final bool isFavorite;
  final bool isBlocked;

  const EnhancedContactListItem({
    super.key,
    required this.contact,
    required this.onTap,
    this.lastMessage,
    this.lastMessageTime,
    this.isOnline = false,
    this.isFavorite = false,
    this.isBlocked = false,
  });

  /// Форматировать время
  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(time.year, time.month, time.day);

    if (messageDate == today) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (messageDate == yesterday) {
      return 'Вчера';
    } else if (now.difference(messageDate).inDays < 7) {
      final days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
      return days[time.weekday - 1];
    } else {
      return '${time.day}.${time.month}';
    }
  }

  /// Получить статус текст
  String _getStatusText() {
    if (isBlocked) {
      return '🚫 Заблокирован';
    }
    if (lastMessage != null) {
      return lastMessage!;
    }
    if (isOnline) {
      return '🟢 В сети';
    }
    return '⚫ Был в сети';
  }

  /// Получить цвет статуса
  Color _getStatusColor(BuildContext context) {
    if (isBlocked) {
      return Colors.red;
    }
    if (isOnline) {
      return Colors.green;
    }
    return Theme.of(context).colorScheme.onSurfaceVariant;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusText = _getStatusText();
    final statusColor = _getStatusColor(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                width: 0.5,
              ),
            ),
          ),
          child: Row(
            children: [
              // Avatar с индикатором онлайна
              Stack(
                children: [
                  CachedAvatarImage(
                    userId: contact.user.uniqueId,
                    displayName: contact.user.displayName,
                    radius: 28,
                    isCircle: true,
                    showOnlineIndicator: true,
                    isOnline: isOnline,
                    onAvatarUpdated: () {
                      AppLogger.d('Avatar updated for: ${contact.user.displayName}', 'ContactItem');
                    },
                  ),
                  // Иконка избранного
                  if (isFavorite)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.star,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),

              // Информация о контакте
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Имя контакта
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            contact.user.displayName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Иконка блокировки
                        if (isBlocked)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Icon(
                              Icons.block,
                              size: 16,
                              color: Colors.red[400],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Статус или последнее сообщение
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 13,
                              color: statusColor,
                              fontWeight: lastMessage != null
                                  ? FontWeight.normal
                                  : FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Время последнего сообщения
              if (lastMessageTime != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatTime(lastMessageTime!),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.grey[500] : Colors.grey[500],
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Иконка непрочитанного
                    if (lastMessage != null)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
