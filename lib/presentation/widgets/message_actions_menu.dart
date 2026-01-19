import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/message_management_provider.dart';

/// Меню действий для сообщения
class MessageActionsMenu extends ConsumerWidget {
  final String messageId;
  final int chatId;
  final String messageContent;
  final bool isOwnMessage;
  final VoidCallback onClose;

  const MessageActionsMenu({
    super.key,
    required this.messageId,
    required this.chatId,
    required this.messageContent,
    required this.isOwnMessage,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Действия с сообщением',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Divider(),
          // Реакция
          ListTile(
            leading: const Icon(Icons.emoji_emotions),
            title: const Text('Добавить реакцию'),
            onTap: () {
              context.pop();
              _showEmojiPicker(context, ref);
            },
          ),
          // Закрепить
          ListTile(
            leading: const Icon(Icons.push_pin),
            title: const Text('Закрепить'),
            onTap: () {
              context.pop();
              _pinMessage(context, ref);
            },
          ),
          // Редактировать (только для своих сообщений)
          if (isOwnMessage)
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Редактировать'),
              onTap: () {
                context.pop();
                _editMessage(context, ref);
              },
            ),
          // Удалить (только для своих сообщений)
          if (isOwnMessage)
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Удалить', style: TextStyle(color: Colors.red)),
              onTap: () {
                context.pop();
                _deleteMessage(context, ref);
              },
            ),
          // Копировать
          ListTile(
            leading: const Icon(Icons.copy),
            title: const Text('Копировать'),
            onTap: () async {
              context.pop();
              // Копирование в буфер обмена
              await Clipboard.setData(ClipboardData(text: messageContent));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Скопировано в буфер обмена')),
                );
              }
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showEmojiPicker(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выберите реакцию'),
        content: GridView.count(
          crossAxisCount: 6,
          children: ['👍', '❤️', '😂', '😮', '😢', '🔥', '👏', '🎉', '🤔', '💯', '✨', '🙏']
              .map((emoji) => GestureDetector(
                    onTap: () {
                      context.pop();
                      ref
                          .read(messageManagementProvider.notifier)
                          .addReaction(messageId: messageId, emoji: emoji);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Реакция добавлена: $emoji')),
                      );
                    },
                    child: Center(
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  ))
              .toList(),
        ),
      ),
    );
  }

  void _editMessage(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: messageContent);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать сообщение'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Введите новый текст сообщения',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              context.pop();
              ref.read(messageManagementProvider.notifier).editMessage(
                    messageId: messageId,
                    content: controller.text,
                  );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Сообщение отредактировано')),
              );
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _pinMessage(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Закрепить сообщение?'),
        content: const Text('Это сообщение будет закреплено в чате'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              context.pop();
              ref.read(messageManagementProvider.notifier).pinMessage(
                    messageId: messageId,
                    chatId: chatId,
                  );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Сообщение закреплено')),
              );
            },
            child: const Text('Закрепить'),
          ),
        ],
      ),
    );
  }

  void _deleteMessage(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить сообщение?'),
        content: const Text('Это действие невозможно отменить'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              context.pop();
              ref.read(messageManagementProvider.notifier).deleteMessage(messageId);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Сообщение удалено')),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }
}
