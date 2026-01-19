import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'cached_avatar_image.dart';
import '../../core/constants/app_constants.dart';

/// Telegram-like chat tile widget - BEAUTIFUL VERSION
class TelegramChatTile extends ConsumerWidget {
  final dynamic chat;

  const TelegramChatTile({
    super.key,
    required this.chat,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Безопасная обработка как Map, так и объектов
    final bool isGroup;
    final String lastMessageTime;
    final int unreadCount;
    final dynamic chatId;
    final String chatName;
    
    if (chat is Map) {
      isGroup = (chat['isGroup'] as bool?) ?? false;
      lastMessageTime = _formatTime(chat['lastMessageTime']);
      unreadCount = (chat['unreadCount'] as int?) ?? 0;
      chatId = chat['id'];
      chatName = (chat['name'] as String?) ?? 'Неизвестный чат, напишите в поддержку.';
    } else {
      // ChatModel object - use correct properties
      isGroup = chat.type == ChatType.group || chat.type == ChatType.channel;
      lastMessageTime = _formatTime(chat.lastMessage?.timestamp ?? chat.updatedAt ?? chat.createdAt);
      unreadCount = chat.unreadCount;
      chatId = chat.id;
      chatName = chat.name ?? 'Неизвестный чат, напишите в поддержку.';
    }
    
    final hasUnread = unreadCount > 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (chatId != null && chatId.toString().isNotEmpty) {
            context.push('/chat/$chatId');
          }
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: hasUnread ? Colors.blue.withValues(alpha: 0.05) : Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              // Avatar с градиентом
              _buildAvatar(isGroup),
              const SizedBox(width: 12),
              // Chat info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name and time
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            chatName,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w600,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: hasUnread ? Colors.blue : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            lastMessageTime,
                            style: TextStyle(
                              fontSize: 12,
                              color: hasUnread ? Colors.white : Colors.grey[500],
                              fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Last message preview
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _getLastMessagePreview(),
                            style: TextStyle(
                              fontSize: 13,
                              color: hasUnread ? Colors.black54 : Colors.grey[500],
                              fontWeight: hasUnread ? FontWeight.w500 : FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasUnread && unreadCount > 0)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0084FF), Color(0xFF0066CC)],
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              unreadCount > 99 ? '99+' : '$unreadCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(bool isGroup) {
    final chatId = (chat is Map) ? (chat['id']?.toString()) : (chat.id?.toString());
    final chatName = (chat is Map) ? (chat['name'] as String?) : (chat.name as String?);
    
    // Для личных чатов используем CachedAvatarImage
    if (!isGroup && chatId != null && chatId.isNotEmpty) {
      return CachedAvatarImage(
        userId: chatId,
        displayName: chatName ?? 'Чат',
        radius: 28,
        isCircle: false,
      );
    }
    
    // Для групповых чатов или если нет chatId - используем fallback
    final color = _getAvatarColor();
    
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: _buildAvatarPlaceholder(isGroup),
    );
  }

  Widget _buildAvatarPlaceholder(bool isGroup) {
    return Center(
      child: Icon(
        isGroup ? Icons.group : Icons.person,
        color: Colors.white,
        size: 28,
      ),
    );
  }

  Color _getAvatarColor() {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.red,
      Colors.purple,
      Colors.orange,
      Colors.pink,
      Colors.teal,
      Colors.indigo,
    ];
    final chatId = (chat is Map) ? chat['id'] : chat.id;
    final index = (chatId?.hashCode ?? 0) % colors.length;
    return colors[index];
  }

  String _formatTime(DateTime? time) {
    if (time == null) return '';
    
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'сейчас';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}м';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}ч';
    } else if (difference.inDays < 7) {
      return DateFormat('E', 'ru_RU').format(time);
    } else {
      return DateFormat('d MMM', 'ru_RU').format(time);
    }
  }

  String _getLastMessagePreview() {
    final String? lastMessageText;
    
    if (chat is Map) {
      lastMessageText = chat['lastMessage'] as String?;
    } else {
      // ChatModel object - lastMessage is MessageModel
      lastMessageText = chat.lastMessage?.content;
    }
    
    if (lastMessageText == null || lastMessageText.isEmpty) {
      return 'Нет сообщений';
    }
    
    // Handle file messages
    if (lastMessageText.startsWith('[image]')) {
      return '📷 Фото';
    } else if (lastMessageText.startsWith('[video]')) {
      return '🎥 Видео';
    } else if (lastMessageText.startsWith('[file]')) {
      return '📎 Файл';
    }
    
    return lastMessageText;
  }
}
