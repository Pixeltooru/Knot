import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/session_provider.dart';
import '../../../core/utils/logger.dart';

class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key});

  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {
  @override
  void initState() {
    super.initState();
    // Загружаем сессии при открытии экрана
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sessionProvider.notifier).loadSessions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = ref.watch(sessionProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Активные устройства'),
        actions: [
          if (sessionState.sessions.length > 1)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Завершить все сессии',
              onPressed: () => _showRevokeAllDialog(context),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(sessionProvider.notifier).loadSessions(),
        child: _buildBody(context, sessionState),
      ),
    );
  }

  Widget _buildBody(BuildContext context, SessionState state) {
    if (state.isLoading && state.sessions.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Ошибка загрузки сессий',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              state.error!,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                ref.read(sessionProvider.notifier).clearError();
                ref.read(sessionProvider.notifier).loadSessions();
              },
              child: const Text('Повторить'),
            ),
          ],
        ),
      );
    }

    if (state.sessions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.devices_other,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'Нет активных сессий',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: state.sessions.length,
      itemBuilder: (context, index) {
        final session = state.sessions[index];
        return _buildSessionCard(context, session);
      },
    );
  }

  Widget _buildSessionCard(BuildContext context, SessionModel session) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm');
    
    DateTime? createdAt;
    DateTime? lastActivity;
    
    try {
      createdAt = DateTime.parse(session.createdAt);
      lastActivity = DateTime.parse(session.lastActivity);
    } catch (e) {
      AppLogger.w('Failed to parse session dates', 'Sessions', e);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  session.deviceIcon,
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              session.deviceDisplayName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (session.isCurrent)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Текущая',
                                style: TextStyle(
                                  color: theme.colorScheme.onPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (session.ipAddress != null)
                        Text(
                          'IP: ${session.ipAddress}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!session.isCurrent)
                  IconButton(
                    icon: const Icon(Icons.logout),
                    tooltip: 'Завершить сессию',
                    onPressed: () => _showDeleteSessionDialog(context, session),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildInfoItem(
                    context,
                    'Создана',
                    createdAt != null 
                        ? dateFormat.format(createdAt)
                        : 'Неизвестно',
                  ),
                ),
                Expanded(
                  child: _buildInfoItem(
                    context,
                    'Последняя активность',
                    lastActivity != null 
                        ? dateFormat.format(lastActivity)
                        : 'Неизвестно',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  void _showDeleteSessionDialog(BuildContext context, SessionModel session) {
    // ✅ КРИТИЧЕСКОЕ: Проверяем если это текущая сессия
    if (session.isCurrent) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Невозможно удалить'),
          content: const Text(
            'Вы не можете завершить текущую сессию. Используйте "Завершить все сессии" чтобы выйти из всех устройств.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('ОК'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Завершить сессию'),
        content: Text(
          'Вы уверены, что хотите завершить сессию на устройстве "${session.deviceDisplayName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              
              navigator.pop();
              
              final success = await ref
                  .read(sessionProvider.notifier)
                  .deleteSession(session.id);
              
              if (success) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Сессия завершена'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                // ✅ КРИТИЧЕСКОЕ: Показываем конкретное сообщение об ошибке
                final error = ref.read(sessionProvider).error ?? 'Ошибка завершения сессии';
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(error),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Завершить'),
          ),
        ],
      ),
    );
  }

  void _showRevokeAllDialog(BuildContext context) {
    final sessionCount = ref.read(sessionProvider).sessions.length - 1; // Исключаем текущую
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Завершить все сессии'),
        content: Text(
          'Вы уверены, что хотите завершить все сессии ($sessionCount) кроме текущей? '
          'Вам потребуется заново войти в аккаунт на всех устройствах.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              
              navigator.pop();
              
              final success = await ref
                  .read(sessionProvider.notifier)
                  .revokeAllSessions();
              
              if (success) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text('Завершено $sessionCount сессий'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Ошибка завершения сессий'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Завершить все'),
          ),
        ],
      ),
    );
  }
}
