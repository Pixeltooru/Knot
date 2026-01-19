import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/subscription_request_provider.dart';
import '../providers/contact_provider.dart';
import '../../core/utils/logger.dart';

/// 🔔 Карточка входящего запроса на подписку
class SubscriptionRequestCard extends ConsumerWidget {
  final String userId;
  final String userName;
  final VoidCallback? onDismiss;

  const SubscriptionRequestCard({
    super.key,
    required this.userId,
    required this.userName,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Заголовок
            Row(
              children: [
                Icon(
                  Icons.person_add,
                  color: Theme.of(context).colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$userName хочет добавить вас в контакты',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Кнопки действий
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Кнопка отклонить
                TextButton(
                  onPressed: () async {
                    try {
                      await ref.read(rejectSubscriptionProvider(userId).future);
                      
                      // Удаляем запрос из провайдера
                      ref.read(subscriptionRequestsProvider.notifier).removeRequest(userId);
                      
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('❌ Запрос от $userName отклонен'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                      onDismiss?.call();
                    } catch (e) {
                      AppLogger.e('Error rejecting subscription: $e', 'SubscriptionRequest');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Ошибка: $e')),
                        );
                      }
                    }
                  },
                  child: Text(
                    'Отклонить',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Кнопка принять
                FilledButton(
                  onPressed: () async {
                    try {
                      AppLogger.d('Confirming subscription for userId: $userId (type: ${userId.runtimeType})', 'SubscriptionRequest');
                      await ref.read(confirmSubscriptionProvider(userId).future);
                      
                      // Удаляем запрос из провайдера
                      ref.read(subscriptionRequestsProvider.notifier).removeRequest(userId);
                      
                      // 🔄 Обновляем контакты
                      try {
                        ref.read(contactsProvider.notifier).loadContacts();
                      } catch (e) {
                        AppLogger.w('Failed to refresh contacts: $e', 'SubscriptionRequest');
                      }
                      
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('✅ $userName добавлен в контакты'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                      onDismiss?.call();
                    } catch (e) {
                      AppLogger.e('Error confirming subscription: $e', 'SubscriptionRequest');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Ошибка: $e')),
                        );
                      }
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: const Text('Принять'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 🔔 Список входящих запросов на подписку
class SubscriptionRequestsList extends ConsumerStatefulWidget {
  const SubscriptionRequestsList({super.key});

  @override
  ConsumerState<SubscriptionRequestsList> createState() => _SubscriptionRequestsListState();
}

class _SubscriptionRequestsListState extends ConsumerState<SubscriptionRequestsList> {
  final Set<String> _dismissedRequests = {};

  @override
  void initState() {
    super.initState();
    // Загружаем запросы при инициализации
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Refresh будет вызван автоматически через watch
    });
  }

  @override
  Widget build(BuildContext context) {
    final requestsState = ref.watch(subscriptionRequestsProvider);

    // Фильтруем уже отклоненные запросы
    final activeRequests = requestsState.requests
        .where((req) => !_dismissedRequests.contains(req['user_id']))
        .toList();

    if (activeRequests.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        // Заголовок
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Icon(
                Icons.notifications_active,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Запросы на добавление в контакты',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${activeRequests.length}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Список запросов
        ...activeRequests.map((request) {
          // Сервер возвращает unique_id, а не user_id
          final userIdValue = request['unique_id'] ?? 
                             request['user_id'] ?? 
                             request['from_id'] ?? 
                             request['requester_id'];
          final userId = (userIdValue ?? 'Unknown').toString();
          final userName = (request['username'] ?? 
                           request['user_name'] ?? 
                           request['from_name'] ?? 
                           request['requester_name'] ?? 
                           userId) as String;

          AppLogger.d('Subscription request card: userId=$userId (from field: ${userIdValue != null ? 'found' : 'NOT FOUND'}), userName=$userName, fullRequest=$request', 'SubscriptionRequestsList');

          return SubscriptionRequestCard(
            userId: userId,
            userName: userName,
            onDismiss: () {
              setState(() {
                _dismissedRequests.add(userId);
              });
            },
          );
        }),
        const SizedBox(height: 8),
      ],
    );
  }
}
