import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/chat_info_controller.dart';
import '../../../data/models/contact_model.dart';
import '../../../core/utils/logger.dart';
import '../../widgets/cached_avatar_image.dart';

/// Screen showing contact information and settings
class ContactInfoScreen extends ConsumerStatefulWidget {
  final ContactModel contact;

  const ContactInfoScreen({
    super.key,
    required this.contact,
  });

  @override
  ConsumerState<ContactInfoScreen> createState() => _ContactInfoScreenState();
}

class _ContactInfoScreenState extends ConsumerState<ContactInfoScreen> {
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final controller = ChatInfoController(ref, context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Информация'),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 24),
            
            // Avatar - загружаем через API с кешированием
            CachedAvatarImage(
              userId: widget.contact.user.uniqueId,
              displayName: widget.contact.user.displayName,
              radius: 60,
            ),
            
            const SizedBox(height: 16),
            
            // Name
            Text(
              widget.contact.user.displayName,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            
            const SizedBox(height: 4),
            
            // Username
            Text(
              '@${widget.contact.user.nickname}',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            
            const SizedBox(height: 8),
            
            // Registration date
            Text(
              'Регистрация: ${_formatDate(widget.contact.user.createdAt)}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            
            const SizedBox(height: 32),
            
            // Settings section
            _buildSettingsSection(controller),
            
            const SizedBox(height: 16),
            
            // Danger zone
            _buildDangerZone(controller),
            
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSection(ChatInfoController controller) {
    return Column(
      children: [
        ListTile(
          leading: Icon(
            _notificationsEnabled
                ? Icons.notifications_active_rounded
                : Icons.notifications_off_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: const Text('Уведомления'),
          subtitle: Text(
            _notificationsEnabled ? 'Включены' : 'Выключены',
          ),
          trailing: Switch(
            value: _notificationsEnabled,
            onChanged: (value) async {
              AppLogger.ui('ContactInfoScreen: Toggle notifications: $value');
              final success = await controller.toggleNotificationSound(
                widget.contact.user.uniqueId,
                value,
              );
              
              if (success) {
                setState(() => _notificationsEnabled = value);
              }
            },
          ),
        ),
        const Divider(),
      ],
    );
  }

  Widget _buildDangerZone(ChatInfoController controller) {
    return Column(
      children: [
        ListTile(
          leading: Icon(
            Icons.delete_sweep_rounded,
            color: Theme.of(context).colorScheme.error,
          ),
          title: const Text('Удалить историю'),
          onTap: () => _showDeleteHistoryDialog(controller),
        ),
        const Divider(),
        ListTile(
          leading: Icon(
            Icons.chat_bubble_outline_rounded,
            color: Theme.of(context).colorScheme.error,
          ),
          title: const Text('Удалить чат'),
          onTap: () => _showDeleteChatDialog(controller),
        ),
        const Divider(),
        ListTile(
          leading: Icon(
            Icons.person_remove_rounded,
            color: Theme.of(context).colorScheme.error,
          ),
          title: const Text('Удалить из контактов'),
          onTap: () => _showDeleteContactDialog(controller),
        ),
      ],
    );
  }

  void _showDeleteHistoryDialog(ChatInfoController controller) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить историю?'),
        content: const Text(
          'Все сообщения будут удалены. Это действие нельзя отменить.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              
              final success = await controller.deleteChatHistory(
                widget.contact.user.uniqueId,
              );
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'История удалена'
                          : 'Ошибка удаления истории',
                    ),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  void _showDeleteChatDialog(ChatInfoController controller) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить чат?'),
        content: const Text(
          'Чат будет удален, но контакт останется в списке.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              
              final success = await controller.deleteChat(
                widget.contact.user.uniqueId,
              );
              
              if (mounted) {
                if (success) {
                  context.pop();
                  context.pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ошибка удаления чата'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  void _showDeleteContactDialog(ChatInfoController controller) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить контакт?'),
        content: const Text(
          'Контакт будет удален из вашего списка. История сообщений также будет удалена.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              
              final success = await controller.deleteContact(
                widget.contact.user.uniqueId,
              );
              
              if (mounted) {
                if (success) {
                  context.pop();
                  context.pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Контакт удален'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ошибка удаления контакта'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Неизвестно';
    
    return '${date.day}.${date.month}.${date.year}';
  }
}
