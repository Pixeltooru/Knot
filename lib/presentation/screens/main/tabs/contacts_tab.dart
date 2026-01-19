import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/contact_provider.dart';
import '../../../providers/avatar_provider.dart';
import '../../../providers/user_status_provider.dart';
import '../../../../core/di/service_locator.dart' show 
  isMhp2SocketConnectedProvider,
  isMhp2SocketAuthenticatedProvider,
  currentMhp2SocketStateProvider;
import '../../../../core/socket/socket_state.dart'; // Для SocketConnectionState
import '../../../widgets/enhanced_contact_list_item.dart';
import '../../../widgets/loading_placeholders.dart';
import '../../../widgets/cached_avatar_image.dart';
import '../../../../core/utils/logger.dart';

class ContactsTab extends ConsumerStatefulWidget {
  const ContactsTab({super.key});

  @override
  ConsumerState<ContactsTab> createState() => _ContactsTabState();
}

class _ContactsTabState extends ConsumerState<ContactsTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => false; // Не сохраняем состояние, обновляем каждый раз
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  // Обновляем данные каждый раз при открытии вкладки
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (mounted) {
      _loadData();
    }
  }
  
  void _loadData() {
    // Загружаем контакты и входящие запросы
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AppLogger.d('[Contacts] Loading data...', 'ContactsTab');
        ref.read(contactsProvider.notifier).loadContacts();
        ref.read(contactsProvider.notifier).loadPendingRequests();
        
        // Предзагружаем аватарки контактов в фоне
        Future.microtask(() async {
          try {
            final contactsState = ref.read(contactsProvider);
            final userIds = contactsState.contacts
                .map((c) => c.user.uniqueId)
                .toList();
            
            if (userIds.isNotEmpty) {
              final avatarNotifier = ref.read(avatarCacheProvider.notifier);
              await avatarNotifier.preloadAvatars(userIds);
              AppLogger.d('📥 Preloaded ${userIds.length} contact avatars', 'ContactsTab');
            }
          } catch (e) {
            AppLogger.w('Failed to preload avatars', 'ContactsTab', e);
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    final contactsState = ref.watch(contactsProvider);

    if (contactsState.isLoading) {
      // ✅ Показываем красивый плейсхолдер загрузки вместо спиннера
      return const ContactListLoadingPlaceholder(itemCount: 8);
    }

    if (contactsState.error != null) {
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
                contactsState.error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  AppLogger.ui('🔍 Нажата кнопка: Повторить загрузку контактов');
                  ref.read(contactsProvider.notifier).loadContacts();
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }

    final hasPendingRequests = contactsState.pendingRequests.isNotEmpty;
    final hasContacts = contactsState.contacts.isNotEmpty;

    if (!hasPendingRequests && !hasContacts) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.people_outline_rounded,
                size: 80,
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 24),
              Text(
                'Нет контактов',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Добавьте друзей для общения',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ✅ WebSocket state removed - используем упрощенный статус подключения
    
    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(contactsProvider.notifier).loadContacts();
        await ref.read(contactsProvider.notifier).loadPendingRequests();
        
        // Предзагружаем аватарки после обновления
        final contactsState = ref.read(contactsProvider);
        final userIds = contactsState.contacts
            .map((c) => c.user.uniqueId)
            .toList();
        
        if (userIds.isNotEmpty) {
          final avatarNotifier = ref.read(avatarCacheProvider.notifier);
          await avatarNotifier.preloadAvatars(userIds);
        }
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: 1 + (hasPendingRequests ? 1 : 0) + contactsState.contacts.length,
        itemBuilder: (context, index) {
          // Показываем статус подключения первым
          if (index == 0) {
            return _buildConnectionStatus(context);
          }
          
          // Показываем секцию входящих запросов
          if (hasPendingRequests && index == 1) {
            return _buildPendingRequestsSection(context, contactsState.pendingRequests);
          }
          
          // Корректируем индекс для контактов (учитываем статус подключения и запросы)
          final contactIndex = hasPendingRequests ? index - 2 : index - 1;
          final contact = contactsState.contacts[contactIndex];
          
          // Получаем статус онлайна
          final userStatusState = ref.watch(userStatusProvider);
          final statusInfo = userStatusState.getStatus(contact.user.uniqueId);
          // ✅ ИСПРАВЛЕНО: Сравниваем строковое представление статуса
          final isOnline = statusInfo?.status.name == 'online';
          
          return EnhancedContactListItem(
            contact: contact,
            onTap: () {
              AppLogger.ui(
                '🔍 Нажат контакт: ${contact.user.displayName} (ID: ${contact.user.uniqueId})',
              );
              context.push(
                '/chat/${contact.user.uniqueId}?name=${Uri.encodeComponent(contact.user.displayName)}',
              );
            },
            isOnline: isOnline,
            isFavorite: contact.isFavorite,
            isBlocked: contact.isBlocked,
          );
        },
      ),
    );
  }

  Widget _buildPendingRequestsSection(BuildContext context, List<SubscriptionRequest> requests) {
    final contactsState = ref.watch(contactsProvider);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Icon(
                Icons.person_add_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Входящие запросы (${requests.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        ...requests.map((request) => _buildPendingRequestCard(context, request)),
        const Divider(height: 24, thickness: 1),
        if (contactsState.contacts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              'Контакты',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPendingRequestCard(BuildContext context, SubscriptionRequest request) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Avatar - используем CachedAvatarImage для загрузки аватара пользователя
            CachedAvatarImage(
              userId: request.uniqueId,
              displayName: request.displayName,
              radius: 28,
            ),
            const SizedBox(width: 16),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.displayName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ID: ${request.uniqueId}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            // Accept button
            FilledButton.icon(
              onPressed: () async {
                AppLogger.ui('🔍 Принятие запроса от: ${request.uniqueId}');
                await ref.read(contactsProvider.notifier).acceptSubscriptionRequest(request.uniqueId);
              },
              icon: const Icon(Icons.check_rounded, size: 20),
              label: const Text('Принять'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Построить статус подключения Socket.IO
  Widget _buildConnectionStatus(BuildContext context) {
    final isConnected = ref.watch(isMhp2SocketConnectedProvider);
    final isAuthenticated = ref.watch(isMhp2SocketAuthenticatedProvider);
    final socketState = ref.watch(currentMhp2SocketStateProvider);

    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (socketState.connectionState == SocketConnectionState.error) {
      statusColor = Colors.red;
      statusText = 'Ошибка подключения';
      statusIcon = Icons.error;
    } else if (socketState.connectionState == SocketConnectionState.connecting) {
      statusColor = Colors.orange;
      statusText = 'Подключение...';
      statusIcon = Icons.sync;
    } else if (socketState.connectionState == SocketConnectionState.reconnecting) {
      statusColor = Colors.yellow;
      statusText = 'Переподключение...';
      statusIcon = Icons.sync;
    } else if (isConnected && isAuthenticated) {
      statusColor = Colors.green;
      statusText = 'Подключено к серверу';
      statusIcon = Icons.check_circle;
    } else if (isConnected && !isAuthenticated) {
      statusColor = Colors.yellow;
      statusText = 'Подключено, аутентификация...';
      statusIcon = Icons.warning;
    } else {
      statusColor = Colors.grey;
      statusText = 'Не подключено';
      statusIcon = Icons.cloud_off;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: statusColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(
              statusIcon,
              size: 16,
              color: statusColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                statusText,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (socketState.connectionState == SocketConnectionState.connecting ||
                socketState.connectionState == SocketConnectionState.reconnecting)
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
