import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/contact_model.dart';
import 'cached_avatar_image.dart';

/// ✅ НОВОЕ: Виджет контакта в стиле Telegram/WhatsApp
class ContactListItem extends ConsumerWidget {
  final ContactModel contact;
  final VoidCallback onTap;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final bool isOnline;

  const ContactListItem({
    super.key,
    required this.contact,
    required this.onTap,
    this.lastMessage,
    this.lastMessageTime,
    this.isOnline = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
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
              // Avatar с индикатором онлайна - используем CachedAvatarImage
              CachedAvatarImage(
                userId: contact.user.uniqueId,
                displayName: contact.user.displayName,
                radius: 28,
                showOnlineIndicator: true,
                isOnline: isOnline,
              ),
              const SizedBox(width: 16),
              // Информация о контакте
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Имя контакта
                    Text(
                      contact.user.displayName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    // Последнее сообщение или статус
                    Text(
                      lastMessage ?? (isOnline ? 'В сети' : 'Был в сети'),
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontWeight: lastMessage != null ? FontWeight.normal : FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Время последнего сообщения
              if (lastMessageTime != null)
                Text(
                  _formatTime(lastMessageTime!),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[500] : Colors.grey[500],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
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
}

/// ✅ НОВОЕ: Список контактов в стиле Telegram/WhatsApp
class ContactListView extends StatelessWidget {
  final List<ContactModel> contacts;
  final Function(ContactModel) onContactTap;
  final Map<String, bool>? onlineStatus;
  final Map<String, String>? lastMessages;
  final Map<String, DateTime>? lastMessageTimes;

  const ContactListView({
    super.key,
    required this.contacts,
    required this.onContactTap,
    this.onlineStatus,
    this.lastMessages,
    this.lastMessageTimes,
  });

  @override
  Widget build(BuildContext context) {
    if (contacts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.contacts_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Нет контактов',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return ContactListItem(
          contact: contact,
          onTap: () => onContactTap(contact),
          isOnline: onlineStatus?[contact.user.uniqueId] ?? false,
          lastMessage: lastMessages?[contact.user.uniqueId],
          lastMessageTime: lastMessageTimes?[contact.user.uniqueId],
        );
      },
    );
  }
}
