import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/notification_settings_provider.dart';
import '../../providers/notification_settings_api_provider.dart';
import '../../../features/notifications/services/native_notification_service.dart';
import '../../../core/theme/flyer_theme.dart';
import '../../../core/utils/logger.dart';

/// Экран настроек уведомлений
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends ConsumerState<NotificationSettingsScreen> {
  @override
  void initState() {
    super.initState();
    AppLogger.lifecycle('NotificationSettingsScreen: initState()');
    Future.microtask(() {
      ref.read(notificationSettingsApiProvider.notifier).loadSettings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(notificationSettingsProvider);
    final settingsNotifier = ref.read(notificationSettingsProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Уведомления'),
      ),
      body: ListView(
        children: [
          // Info Card
          if (settings.isInDoNotDisturbMode)
            Card(
              color: FlyerTheme.warning.withValues(alpha: 0.1),
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.do_not_disturb, color: FlyerTheme.warning),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Режим «Не беспокоить» активен',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Основные уведомления
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'ОСНОВНЫЕ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: FlyerTheme.neutral500,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Уведомления сообщений'),
            subtitle: const Text('Получать push-уведомления о новых сообщениях'),
            value: settings.messageNotifications,
            onChanged: (value) async {
              await settingsNotifier.setMessageNotifications(value);
              await NativeNotificationService().reloadSettings();
            },
            secondary: const Icon(Icons.message),
          ),
          SwitchListTile(
            title: const Text('Звук'),
            subtitle: const Text('Воспроизводить звук при получении уведомления'),
            value: settings.soundEnabled,
            onChanged: settings.messageNotifications
                ? (value) async {
                    await settingsNotifier.setSoundEnabled(value);
                    await NativeNotificationService().reloadSettings();
                  }
                : null,
            secondary: const Icon(Icons.volume_up),
          ),
          SwitchListTile(
            title: const Text('Вибрация'),
            subtitle: const Text('Вибрировать при получении уведомления'),
            value: settings.vibrationEnabled,
            onChanged: settings.messageNotifications
                ? (value) async {
                    await settingsNotifier.setVibrationEnabled(value);
                    await NativeNotificationService().reloadSettings();
                  }
                : null,
            secondary: const Icon(Icons.vibration),
          ),
          SwitchListTile(
            title: const Text('Предпросмотр сообщения'),
            subtitle: const Text('Показывать текст сообщения в уведомлении'),
            value: settings.showPreview,
            onChanged: settings.messageNotifications
                ? (value) => settingsNotifier.setShowPreview(value)
                : null,
            secondary: const Icon(Icons.preview),
          ),

          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'ТИПЫ УВЕДОМЛЕНИЙ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: FlyerTheme.neutral500,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Уведомления в приложении'),
            subtitle: const Text('Показывать всплывающие уведомления'),
            value: settings.inAppNotifications,
            onChanged: (value) => settingsNotifier.setInAppNotifications(value),
            secondary: const Icon(Icons.notifications_active),
          ),
          SwitchListTile(
            title: const Text('Уведомления звонков'),
            subtitle: const Text('Получать уведомления о входящих звонках'),
            value: settings.callNotifications,
            onChanged: settings.messageNotifications
                ? (value) async {
                    await settingsNotifier.setCallNotifications(value);
                    await NativeNotificationService().reloadSettings();
                  }
                : null,
            secondary: const Icon(Icons.call),
          ),
          SwitchListTile(
            title: const Text('Групповые чаты'),
            subtitle: const Text('Уведомления из групповых чатов'),
            value: settings.groupNotifications,
            onChanged: settings.messageNotifications
                ? (value) async {
                    await settingsNotifier.setGroupNotifications(value);
                    await NativeNotificationService().reloadSettings();
                  }
                : null,
            secondary: const Icon(Icons.group),
          ),
          SwitchListTile(
            title: const Text('Запросы в контакты'),
            subtitle: const Text('Уведомления о запросах добавления в контакты'),
            value: settings.contactRequestNotifications,
            onChanged: settings.messageNotifications
                ? (value) async {
                    await settingsNotifier.setContactRequestNotifications(value);
                    await NativeNotificationService().reloadSettings();
                  }
                : null,
            secondary: const Icon(Icons.person_add),
          ),
          SwitchListTile(
            title: const Text('Системные уведомления'),
            subtitle: const Text('Уведомления о подключении и системных событиях'),
            value: settings.systemNotifications,
            onChanged: (value) async {
              await settingsNotifier.setSystemNotifications(value);
              await NativeNotificationService().reloadSettings();
            },
            secondary: const Icon(Icons.settings_applications),
          ),

          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'НЕ БЕСПОКОИТЬ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: FlyerTheme.neutral500,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Не беспокоить'),
            subtitle: Text(settings.doNotDisturb
                ? 'С ${settings.doNotDisturbStart}:00 до ${settings.doNotDisturbEnd}:00'
                : 'Отключить уведомления в определенное время'),
            value: settings.doNotDisturb,
            onChanged: (value) async {
              await settingsNotifier.setDoNotDisturb(value);
              await NativeNotificationService().reloadSettings();
            },
            secondary: const Icon(Icons.do_not_disturb),
          ),
          if (settings.doNotDisturb) ...[
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Время начала'),
              subtitle: Text('${settings.doNotDisturbStart}:00'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showTimePicker(
                context,
                settings.doNotDisturbStart,
                (hour) async {
                  await settingsNotifier.setDoNotDisturbStart(hour);
                  await NativeNotificationService().reloadSettings();
                },
              ),
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Время окончания'),
              subtitle: Text('${settings.doNotDisturbEnd}:00'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showTimePicker(
                context,
                settings.doNotDisturbEnd,
                (hour) async {
                  await settingsNotifier.setDoNotDisturbEnd(hour);
                  await NativeNotificationService().reloadSettings();
                },
              ),
            ),
          ],
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _testNotification(context, ref),
                    icon: const Icon(Icons.notifications_active),
                    label: const Text('Тестовое уведомление'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _resetToDefaults(context, settingsNotifier),
                    icon: const Icon(Icons.restore),
                    label: const Text('Сбросить к настройкам по умолчанию'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showTimePicker(
    BuildContext context,
    int initialHour,
    Function(int) onSelected,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выберите час'),
        content: SizedBox(
          width: 300,
          height: 400,
          child: ListView.builder(
            itemCount: 24,
            itemBuilder: (context, index) {
              return ListTile(
                title: Text('${index.toString().padLeft(2, '0')}:00'),
                selected: index == initialHour,
                onTap: () {
                  onSelected(index);
                  Navigator.of(context).pop();
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
        ],
      ),
    );
  }

  void _testNotification(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(notificationSettingsProvider);
    
    if (!settings.messageNotifications) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Уведомления отключены! Включите их для теста.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    // Показываем реальное системное уведомление
    try {
      await NativeNotificationService().showMessage(
        senderName: 'Тестовое уведомление',
        message: '🔔 Это тестовое уведомление! Если вы его видите — всё работает корректно.',
        chatId: 'test',
        messageId: 'test_${DateTime.now().millisecondsSinceEpoch}',
      );
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Тестовое уведомление отправлено!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _resetToDefaults(
    BuildContext context,
    NotificationSettingsNotifier settingsNotifier,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Сбросить настройки'),
        content: const Text(
          'Вы уверены, что хотите сбросить все настройки уведомлений к значениям по умолчанию?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              await settingsNotifier.resetToDefaults();
              await NativeNotificationService().reloadSettings();
              
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ Настройки сброшены к значениям по умолчанию'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
  }
}
