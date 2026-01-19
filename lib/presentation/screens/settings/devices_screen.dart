import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/device_management_provider.dart';
import '../../../core/utils/logger.dart';

/// Экран управления устройствами
class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  @override
  void initState() {
    super.initState();
    AppLogger.lifecycle('DevicesScreen: initState()');
    Future.microtask(() {
      ref.read(deviceManagementProvider.notifier).loadDevices();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(deviceManagementProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Устройства'),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Активные сессии'),
                  content: const Text(
                    'Здесь отображаются все устройства, с которых вы входили в аккаунт. '
                    'Вы можете завершить сессию на любом устройстве.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Понятно'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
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
                      Text('Ошибка: ${state.error}'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          ref.read(deviceManagementProvider.notifier).loadDevices();
                        },
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                )
              : ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Текущая сессия',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ),
                    ...state.devices
                        .where((d) => d.isCurrent)
                        .map((d) => _buildDeviceCard(d)),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Другие сессии',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          TextButton(
                            onPressed: _showTerminateAllDialog,
                            child: const Text('Завершить все'),
                          ),
                        ],
                      ),
                    ),
                    ...state.devices
                        .where((d) => !d.isCurrent)
                        .map((d) => _buildDeviceCard(d)),
                  ],
                ),
    );
  }

  Widget _buildDeviceCard(DeviceModel device) {
    final IconData icon = device.deviceType.contains('windows') ||
            device.deviceName.contains('Windows')
        ? Icons.computer
        : device.deviceType.contains('android') ||
                device.deviceName.contains('Android')
            ? Icons.phone_android
            : Icons.devices;

    final lastSeenText = device.lastSeen != null
        ? _formatLastSeen(device.lastSeen!)
        : 'Неизвестно';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Icon(icon),
        title: Text(device.deviceName),
        subtitle: Text(lastSeenText),
        trailing: device.isCurrent
            ? Chip(
                label: const Text('Текущее'),
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              )
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => _showTerminateDialog(device),
              ),
      ),
    );
  }

  String _formatLastSeen(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return 'Сейчас';
    if (diff.inMinutes < 60) return '${diff.inMinutes} мин назад';
    if (diff.inHours < 24) return '${diff.inHours} ч назад';
    if (diff.inDays < 7) return '${diff.inDays} дн назад';
    
    return dateTime.toString().split(' ')[0];
  }

  void _showTerminateDialog(DeviceModel device) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Завершить сессию?'),
        content: Text('Вы выйдете из аккаунта на устройстве "${device.deviceName}"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(deviceManagementProvider.notifier).removeDevice(device.deviceId);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Сессия завершена')),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Завершить'),
          ),
        ],
      ),
    );
  }

  void _showTerminateAllDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Завершить все сессии?'),
        content: const Text(
          'Вы выйдете из аккаунта на всех устройствах, кроме текущего.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final state = ref.read(deviceManagementProvider);
              for (final device in state.devices) {
                if (!device.isCurrent) {
                  ref.read(deviceManagementProvider.notifier).removeDevice(device.deviceId);
                }
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Все сессии завершены')),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Завершить все'),
          ),
        ],
      ),
    );
  }
}
