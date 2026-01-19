import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/chat_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../../core/utils/logger.dart';
import '../widgets/featured_groups_section.dart';
import '../../../widgets/cached_avatar_image.dart';

class ChatsTab extends ConsumerWidget {
  const ChatsTab({super.key});

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inDays > 0) {
      return '${timestamp.day}.${timestamp.month}';
    } else {
      return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatsState = ref.watch(chatsProvider);
    final authState = ref.watch(authProvider);

    if (chatsState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (chatsState.error != null) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Ошибка загрузки',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                chatsState.error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  AppLogger.ui('🔍 Нажата кнопка: Повторить загрузку чатов');
                  ref.read(chatsProvider.notifier).loadChats();
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }

    if (chatsState.chats.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.chat_bubble_outline_rounded,
                size: 80,
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 24),
              Text(
                'Нет чатов',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Создайте группу или начните общение',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Разделяем чаты на рекомендуемые и обычные
    final featuredChats = chatsState.chats.take(3).toList();
    final regularChats = chatsState.chats.skip(3).toList();

    return RefreshIndicator(
      onRefresh: () => ref.read(chatsProvider.notifier).loadChats(),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: (featuredChats.isNotEmpty ? 1 : 0) + regularChats.length,
        itemBuilder: (context, index) {
          // Первый элемент - секция рекомендуемых групп
          if (index == 0 && featuredChats.isNotEmpty) {
            return FeaturedGroupsSection(
              groups: featuredChats,
              onViewAll: () {
                AppLogger.ui('🔍 Нажата кнопка: Все группы');
              },
            );
          }

          // Остальные элементы - обычные чаты
          final chatIndex = featuredChats.isNotEmpty ? index - 1 : index;
          final chat = regularChats[chatIndex];
          return Card(
            margin: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 6,
            ),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
                width: 1,
              ),
            ),
            child: InkWell(
              onTap: () {
                final displayName = chat.displayName(authState.user?.uniqueId ?? '');
                AppLogger.ui(
                  '🔍 Нажат чат: $displayName (ID: ${chat.id})',
                );
                context.push(
                  '/chat/${chat.id}?name=${Uri.encodeComponent(displayName)}&group=true',
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Avatar - для групповых чатов используем CachedAvatarImage
                    CachedAvatarImage(
                      userId: chat.id,
                      displayName: chat.displayName(authState.user?.uniqueId ?? ''),
                      radius: 28,
                    ),
                    const SizedBox(width: 16),
                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  chat.displayName(authState.user?.uniqueId ?? ''),
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (chat.lastMessage != null)
                                Text(
                                  _formatTime(chat.lastMessage!.timestamp),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  chat.lastMessage?.content ?? 'Нет сообщений',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (chat.unreadCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${chat.unreadCount}',
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.onPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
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
        },
      ),
    );
  }
}
