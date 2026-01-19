import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/logger.dart';

class ChatAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final String chatName;
  final bool isGroup;
  final bool isConnected;
  final dynamic recipientStatus; // UserStatusModel
  final VoidCallback? onCallPressed;
  final VoidCallback? onVideoCallPressed;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onBackPressed;
  final VoidCallback? onMembersPressed;

  const ChatAppBar({
    required this.chatName,
    required this.isGroup,
    required this.isConnected,
    this.recipientStatus,
    this.onCallPressed,
    this.onVideoCallPressed,
    this.onMenuPressed,
    this.onBackPressed,
    this.onMembersPressed,
    super.key,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 1,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: onBackPressed ?? () => Navigator.pop(context),
        tooltip: 'Назад',
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            chatName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (!isGroup && recipientStatus != null)
            Text(
              recipientStatus?.status?.displayName ?? 'Неизвестно',
              style: TextStyle(
                fontSize: 12,
                color: recipientStatus?.status?.toString().contains('online') == true
                    ? Colors.green
                    : Colors.grey,
                fontWeight: FontWeight.normal,
              ),
            ),
          if (!isConnected)
            const Text(
              'Нет связи',
              style: TextStyle(
                fontSize: 11,
                color: Colors.orange,
                fontWeight: FontWeight.normal,
              ),
            ),
        ],
      ),
      actions: [
        // Кнопка звонка (только для личных чатов)
        if (!isGroup)
          IconButton(
            icon: const Icon(Icons.phone_rounded),
            tooltip: isConnected ? 'Позвонить' : 'WebSocket не подключен',
            onPressed: isConnected ? onCallPressed : null,
          ),
        // Кнопка видеозвонка (только для личных чатов)
        if (!isGroup)
          IconButton(
            icon: const Icon(Icons.videocam_rounded),
            tooltip: isConnected ? 'Видеозвонок' : 'WebSocket не подключен',
            onPressed: isConnected ? onVideoCallPressed : null,
          ),
        // Кнопка участников (только для групп)
        if (isGroup)
          IconButton(
            icon: const Icon(Icons.people_rounded),
            tooltip: 'Участники',
            onPressed: onMembersPressed,
          ),
        // Меню
        PopupMenuButton<String>(
          itemBuilder: (context) => <PopupMenuEntry<String>>[
            const PopupMenuItem(
              value: 'search',
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Поиск'),
                ],
              ),
            ),
            if (!isGroup)
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Профиль'),
                  ],
                ),
              ),
            if (isGroup)
              const PopupMenuItem(
                value: 'group_info',
                child: Row(
                  children: [
                    Icon(Icons.info_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Инфо о группе'),
                  ],
                ),
              ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'notifications',
              child: Row(
                children: [
                  Icon(Icons.notifications_off_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Отключить уведомления'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'export',
              child: Row(
                children: [
                  Icon(Icons.download_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Экспорт'),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'reset_encryption',
              child: Row(
                children: [
                  Icon(Icons.lock_reset_rounded, size: 20, color: Colors.orange),
                  SizedBox(width: 12),
                  Text(
                    'Сбросить шифрование',
                    style: TextStyle(color: Colors.orange),
                  ),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'clear',
              child: Row(
                children: [
                  Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
                  SizedBox(width: 12),
                  Text(
                    'Очистить историю',
                    style: TextStyle(color: Colors.red),
                  ),
                ],
              ),
            ),
          ],
          onSelected: onMenuPressed != null
              ? (value) {
                  AppLogger.ui('🔍 Chat menu action: $value');
                  onMenuPressed!();
                }
              : null,
        ),
      ],
    );
  }
}
