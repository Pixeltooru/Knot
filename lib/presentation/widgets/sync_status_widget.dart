import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Статус синхронизации данных
enum SyncStatus {
  idle,        // Нет активной синхронизации
  syncing,     // Идет синхронизация
  success,     // Успешно синхронизировано
  error,       // Ошибка синхронизации
}

/// Провайдер для управления статусом синхронизации
final syncStatusProvider = StateProvider<SyncStatus>((ref) => SyncStatus.idle);

/// Провайдер для сообщения о синхронизации
final syncMessageProvider = StateProvider<String?>((ref) => null);

/// ✅ НОВОЕ: Виджет статуса синхронизации данных
/// Показывает лоадер при обновлении данных
class SyncStatusWidget extends ConsumerWidget {
  const SyncStatusWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncStatus = ref.watch(syncStatusProvider);
    final syncMessage = ref.watch(syncMessageProvider);
    
    // Не показываем если нет активной синхронизации
    if (syncStatus == SyncStatus.idle) {
      return const SizedBox.shrink();
    }
    
    Color statusColor;
    IconData statusIcon;
    String statusText;
    bool showLoader = false;
    
    switch (syncStatus) {
      case SyncStatus.syncing:
        statusColor = Colors.blue;
        statusIcon = Icons.sync;
        statusText = syncMessage ?? 'Обновление данных...';
        showLoader = true;
        break;
      
      case SyncStatus.success:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = syncMessage ?? 'Данные обновлены';
        showLoader = false;
        break;
      
      case SyncStatus.error:
        statusColor = Colors.red;
        statusIcon = Icons.error;
        statusText = syncMessage ?? 'Ошибка обновления';
        showLoader = false;
        break;
      
      case SyncStatus.idle:
        return const SizedBox.shrink();
    }
    
    return Container(
      color: statusColor.withValues(alpha: 0.1),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          if (showLoader)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            )
          else
            Icon(statusIcon, color: statusColor, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              statusText,
              style: TextStyle(
                color: statusColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ✅ НОВОЕ: Расширенный лоадер для полного экрана
class FullScreenSyncLoader extends ConsumerWidget {
  final String message;
  
  const FullScreenSyncLoader({
    super.key,
    this.message = 'Загрузка данных...',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 50,
            height: 50,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

/// ✅ НОВОЕ: Компактный лоадер для встраивания в UI
class CompactSyncLoader extends StatelessWidget {
  final String? message;
  final double size;
  
  const CompactSyncLoader({
    super.key,
    this.message,
    this.size = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).primaryColor,
            ),
          ),
        ),
        if (message != null) ...[
          const SizedBox(width: 8),
          Text(
            message!,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
