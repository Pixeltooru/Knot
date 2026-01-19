import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:chat_bubbles/chat_bubbles.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import '../../core/theme/flyer_theme.dart';
import 'cached_avatar_image.dart';

/// 💬 Стилизованный пузырь сообщения с красивым дизайном
class StyledMessageBubble extends ConsumerWidget {
  final types.Message message;
  final types.User currentUser;
  final bool isGroup;
  final VoidCallback? onLongPress;

  const StyledMessageBubble({
    super.key,
    required this.message,
    required this.currentUser,
    this.isGroup = false,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSent = message.author.id == currentUser.id;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Получаем текст сообщения
    String messageText = '';
    if (message is types.TextMessage) {
      messageText = (message as types.TextMessage).text;
    }

    return GestureDetector(
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: Row(
          mainAxisAlignment:
              isSent ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Аватар отправителя (для групповых чатов и входящих сообщений)
            if (!isSent && isGroup)
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 2),
                child: CachedAvatarImage(
                  userId: message.author.id,
                  displayName: message.author.firstName ?? '?',
                  radius: 16,
                ),
              ),
            // Основной пузырь сообщения
            Flexible(
              child: _buildMessageBubble(context, isSent, isDark, messageText),
            ),
          ],
        ),
      ),
    );
  }

  /// Построить пузырь сообщения
  Widget _buildMessageBubble(
    BuildContext context,
    bool isSent,
    bool isDark,
    String messageText,
  ) {
    final bubbleColor = isSent
        ? FlyerTheme.primaryBlue
        : (isDark ? FlyerTheme.neutral800 : FlyerTheme.neutral100);

    final textColor = isSent
        ? Colors.white
        : (isDark ? Colors.white : FlyerTheme.neutral900);

    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(isSent ? 18 : 4),
          bottomRight: Radius.circular(isSent ? 4 : 18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Имя отправителя (для групповых чатов)
          if (!isSent && isGroup)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                message.author.firstName ?? 'Unknown',
                style: TextStyle(
                  color: textColor.withValues(alpha: 0.7),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          // Текст сообщения
          Text(
            messageText,
            style: TextStyle(
              color: textColor,
              fontSize: 15,
              height: 1.3,
            ),
          ),
          // Время отправки
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(
                    message.createdAt is int
                        ? DateTime.fromMillisecondsSinceEpoch(message.createdAt as int)
                        : (message.createdAt as DateTime?) ?? DateTime.now(),
                  ),
                  style: TextStyle(
                    color: textColor.withValues(alpha: 0.6),
                    fontSize: 11,
                  ),
                ),
                if (isSent) ...[
                  const SizedBox(width: 4),
                  _buildStatusIcon(message),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Построить иконку статуса сообщения
  Widget _buildStatusIcon(types.Message message) {
    IconData icon;
    Color color;

    // Определяем статус по типу сообщения
    if (message is types.TextMessage) {
      // Предполагаем, что сообщение отправлено если оно здесь
      icon = Icons.done_all;
      color = Colors.white.withValues(alpha: 0.8);
    } else {
      icon = Icons.done;
      color = Colors.white.withValues(alpha: 0.6);
    }

    return Icon(
      icon,
      size: 12,
      color: color,
    );
  }

  /// Форматировать время сообщения
  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (messageDate == yesterday) {
      return 'Вчера ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else {
      return '${dateTime.day}.${dateTime.month}.${dateTime.year}';
    }
  }
}

/// 💬 Альтернативный стилизованный пузырь с использованием chat_bubbles пакета
class ChatBubbleStyled extends StatelessWidget {
  final String text;
  final bool isSent;
  final DateTime? timestamp;
  final String? senderName;
  final bool showAvatar;

  const ChatBubbleStyled({
    super.key,
    required this.text,
    required this.isSent,
    this.timestamp,
    this.senderName,
    this.showAvatar = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Column(
        crossAxisAlignment:
            isSent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Имя отправителя (для групповых чатов)
          if (!isSent && senderName != null)
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 4),
              child: Text(
                senderName!,
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          // Основной пузырь
          BubbleSpecialOne(
            text: text,
            isSender: isSent,
            color: isSent
                ? FlyerTheme.primaryBlue
                : (isDark ? FlyerTheme.neutral800 : FlyerTheme.neutral100),
            textStyle: TextStyle(
              color: isSent
                  ? Colors.white
                  : (isDark ? Colors.white : FlyerTheme.neutral900),
              fontSize: 15,
              height: 1.3,
            ),
            tail: true,
            sent: isSent,
          ),
          // Время отправки
          if (timestamp != null)
            Padding(
              padding: EdgeInsets.only(
                left: isSent ? 0 : 8,
                right: isSent ? 8 : 0,
                top: 2,
              ),
              child: Text(
                _formatTime(timestamp!),
                style: TextStyle(
                  color: isDark ? Colors.grey[500] : Colors.grey[600],
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Форматировать время сообщения
  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (messageDate == yesterday) {
      return 'Вчера';
    } else {
      return '${dateTime.day}.${dateTime.month}';
    }
  }
}
