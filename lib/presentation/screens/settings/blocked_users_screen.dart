import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/user_blocking_provider.dart';
import '../../../core/utils/logger.dart';

class BlockedUsersScreen extends ConsumerStatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  ConsumerState<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends ConsumerState<BlockedUsersScreen> {
  @override
  void initState() {
    super.initState();
    AppLogger.lifecycle('BlockedUsersScreen: initState()');
    Future.microtask(() {
      ref.read(userBlockingProvider.notifier).loadBlockedUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(userBlockingProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Заблокированные пользователи'),
        elevation: 0,
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        'Ошибка: ${state.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          ref.read(userBlockingProvider.notifier).loadBlockedUsers();
                        },
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                )
              : state.blockedUsers.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            size: 48,
                            color: Colors.green,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Нет заблокированных пользователей',
                            style: TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: state.blockedUsers.length,
                      itemBuilder: (context, index) {
                        final userId = state.blockedUsers[index];
                        return ListTile(
                          title: Text(userId),
                          trailing: IconButton(
                            icon: const Icon(Icons.block, color: Colors.red),
                            onPressed: () {
                              _showUnblockDialog(context, userId);
                            },
                          ),
                        );
                      },
                    ),
    );
  }

  void _showUnblockDialog(BuildContext context, String userId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Разблокировать пользователя?'),
        content: Text('Вы уверены, что хотите разблокировать $userId?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(userBlockingProvider.notifier).unblockUser(userId);
            },
            child: const Text('Разблокировать'),
          ),
        ],
      ),
    );
  }
}
