import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Экран управления хранилищем
class StorageSettingsScreen extends ConsumerStatefulWidget {
  const StorageSettingsScreen({super.key});

  @override
  ConsumerState<StorageSettingsScreen> createState() =>
      _StorageSettingsScreenState();
}

class _StorageSettingsScreenState extends ConsumerState<StorageSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Хранилище'),
      ),
      body: ListView(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Использование памяти',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  _buildStorageRow('Сообщения', '~45 МБ'),
                  _buildStorageRow('Медиа', '~120 МБ'),
                  _buildStorageRow('Кэш', '~30 МБ'),
                  _buildStorageRow('Документы', '~15 МБ'),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Всего',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        '~210 МБ',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Очистить кэш'),
            subtitle: const Text('Удалить временные файлы'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showClearCacheDialog,
          ),
          ListTile(
            leading: const Icon(Icons.folder_delete),
            title: const Text('Управление данными'),
            subtitle: const Text('Удалить старые медиа файлы'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Автоочистка кэша'),
            subtitle: const Text('Удалять старый кэш автоматически'),
            value: true,
            onChanged: (value) {},
          ),
        ],
      ),
    );
  }

  Widget _buildStorageRow(String label, String size) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            size,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  void _showClearCacheDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Очистить кэш?'),
        content: const Text('Это освободит около 30 МБ памяти.'),
        actions: [
          TextButton(
            onPressed: () {
              if (context.mounted) {
                if (context.mounted) {
                  context.pop();
                }
              }
            },
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              context.pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Кэш очищен')),
              );
            },
            child: const Text('Очистить'),
          ),
        ],
      ),
    );
  }
}
