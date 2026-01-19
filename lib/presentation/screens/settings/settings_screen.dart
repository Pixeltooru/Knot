import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../../core/services/app_version_service.dart';
import '../../widgets/cached_avatar_image.dart';
import 'profile_edit_screen.dart';
import 'notification_settings_screen.dart';
import 'privacy_settings_screen.dart';
import 'chat_settings_screen.dart';
import 'theme_settings_screen.dart';
import 'storage_settings_screen.dart';
import 'server_settings_screen.dart';
import 'security_analytics_screen.dart';
import 'devices_screen.dart';
import 'blocked_users_screen.dart';
import 'logs_viewer_screen.dart';
import '../contacts/add_contact_by_id_screen.dart';

/// Экран настроек приложения
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки'),
      ),
      body: ListView(
        children: [
          // Информация о пользователе
          if (user != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
              child: Column(
                children: [
                  CachedAvatarImage(
                    userId: user.uniqueId,
                    displayName: user.displayName,
                    radius: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.displayName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ID: ${user.uniqueId}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onPrimaryContainer.withValues(alpha: 0.7),
                        ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ProfileEditScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Редактировать профиль'),
                  ),
                ],
              ),
            ),
            const Divider(),
          ],

          // Основные настройки
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Уведомления'),
            subtitle: const Text('Настройка push-уведомлений'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationSettingsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.security),
            title: const Text('Конфиденциальность'),
            subtitle: const Text('Безопасность и приватность'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PrivacySettingsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.chat),
            title: const Text('Чаты'),
            subtitle: const Text('Настройки чатов и сообщений'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ChatSettingsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.palette),
            title: const Text('Внешний вид'),
            subtitle: const Text('Тема и оформление'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ThemeSettingsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Язык'),
            subtitle: const Text('Русский'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Смена языка будет доступна в будущих версиях')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.dns),
            title: const Text('Сервер подключения'),
            subtitle: const Text('Выбор сервера для подключения'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ServerSettingsScreen(),
                ),
              );
            },
          ),

          const Divider(),

          // Дополнительно
          ListTile(
            leading: const Icon(Icons.storage),
            title: const Text('Хранилище'),
            subtitle: const Text('Управление данными'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StorageSettingsScreen(),
                ),
              );
            },
          ),
          // ✅ Аналитика безопасности
          ListTile(
            leading: const Icon(Icons.security),
            title: const Text('Security Analytics'),
            subtitle: const Text('Account activity & threats'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SecurityAnalyticsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.devices),
            title: const Text('Активные устройства'),
            subtitle: const Text('Управление сессиями'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DevicesScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.block),
            title: const Text('Заблокированные пользователи'),
            subtitle: const Text('Управление блокировкой'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BlockedUsersScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.search),
            title: const Text('Поиск контактов'),
            subtitle: const Text('Найти новых пользователей'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddContactByIdScreen(),
                ),
              );
            },
          ),

          const Divider(),

          // Логирование и отладка
          ListTile(
            leading: const Icon(Icons.bug_report),
            title: const Text('Логи приложения'),
            subtitle: const Text('Просмотр и экспорт логов'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LogsViewerScreen(),
                ),
              );
            },
          ),
          
          // ✅ НОВЫЙ: Тестирование транспортов Socket.IO
          ListTile(
            leading: const Icon(Icons.network_check),
            title: const Text('Тест транспортов'),
            subtitle: const Text('WebSocket vs Long Polling'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              context.push('/transport-test');
            },
          ),

          const Divider(),

          // О приложении
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('О приложении'),
            subtitle: Text('Knot Messenger v${AppVersionService.getCachedVersion() ?? "1.0.0"}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'Knot Messenger',
                applicationVersion: AppVersionService.getCachedVersion() ?? '1.0.0',
                applicationIcon: const Icon(Icons.chat, size: 48),
                children: [
                  const Text('Безопасный мессенджер с end-to-end шифрованием'),
                  const SizedBox(height: 8),
                  const Text('© 2025 Pixeltoo Lab'),
                ],
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.help),
            title: const Text('Помощь'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Раздел помощи в разработке')),
              );
            },
          ),

          const Divider(),

          // Выход
          ListTile(
            leading: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
            title: Text(
              'Выйти из аккаунта',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Выход'),
                  content: const Text('Вы уверены, что хотите выйти из аккаунта?'),
                  actions: [
                    TextButton(
                      onPressed: () => context.pop(),
                      child: const Text('Отмена'),
                    ),
                    FilledButton(
                      onPressed: () async {
                        context.pop();
                        await ref.read(authProvider.notifier).logout();
                        if (context.mounted) {
                          context.go('/login');
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.error,
                      ),
                      child: const Text('Выйти'),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
