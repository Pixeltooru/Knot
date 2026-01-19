import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';

/// Тип уведомления
enum NotificationType {
  success,  // Успех (зелёный)
  error,    // Ошибка (красный)
  warning,  // Предупреждение (оранжевый)
  info,     // Информация (синий)
}

/// Модель уведомления
class AppNotification {
  final String message;
  final NotificationType type;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppNotification({
    required this.message,
    required this.type,
    this.duration = const Duration(seconds: 3),
    this.actionLabel,
    this.onAction,
  });
}

/// Состояние провайдера уведомлений
class NotificationState {
  final AppNotification? currentNotification;
  final List<AppNotification> queue;

  const NotificationState({
    this.currentNotification,
    this.queue = const [],
  });

  NotificationState copyWith({
    AppNotification? currentNotification,
    List<AppNotification>? queue,
  }) {
    return NotificationState(
      currentNotification: currentNotification,
      queue: queue ?? this.queue,
    );
  }
}

/// Провайдер для управления глобальными уведомлениями
class NotificationNotifier extends StateNotifier<NotificationState> {
  NotificationNotifier() : super(const NotificationState());

  // Глобальный ключ для доступа к ScaffoldMessenger
  GlobalKey<ScaffoldMessengerState>? _scaffoldMessengerKey;

  /// Установить глобальный ключ ScaffoldMessenger
  void setScaffoldMessengerKey(GlobalKey<ScaffoldMessengerState> key) {
    _scaffoldMessengerKey = key;
    AppLogger.d('ScaffoldMessenger key set', 'Notification');
  }

  /// Показать успешное уведомление (зелёный)
  void showSuccess(
    String message, {
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _showNotification(
      AppNotification(
        message: message,
        type: NotificationType.success,
        duration: duration,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }

  /// Показать уведомление об ошибке (красный)
  void showError(
    String message, {
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _showNotification(
      AppNotification(
        message: message,
        type: NotificationType.error,
        duration: duration,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }

  /// Показать предупреждение (оранжевый)
  void showWarning(
    String message, {
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _showNotification(
      AppNotification(
        message: message,
        type: NotificationType.warning,
        duration: duration,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }

  /// Показать информационное уведомление (синий)
  void showInfo(
    String message, {
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _showNotification(
      AppNotification(
        message: message,
        type: NotificationType.info,
        duration: duration,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }

  /// Внутренний метод для показа уведомления
  void _showNotification(AppNotification notification) {
    AppLogger.i(
      'Showing ${notification.type.name} notification: ${notification.message}',
      'Notification',
    );

    if (_scaffoldMessengerKey?.currentState == null) {
      AppLogger.w(
        'ScaffoldMessenger not available, notification not shown',
        'Notification',
      );
      return;
    }

    // Получаем цвет и иконку в зависимости от типа
    final colors = _getNotificationColors(notification.type);
    final icon = _getNotificationIcon(notification.type);

    // Показываем SnackBar
    _scaffoldMessengerKey!.currentState!.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                notification.message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: colors.backgroundColor,
        duration: notification.duration,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        action: notification.actionLabel != null
            ? SnackBarAction(
                label: notification.actionLabel!,
                textColor: Colors.white,
                onPressed: notification.onAction ?? () {},
              )
            : null,
      ),
    );

    // Обновляем состояние
    state = state.copyWith(currentNotification: notification);
  }

  /// Получить цвета для типа уведомления
  _NotificationColors _getNotificationColors(NotificationType type) {
    switch (type) {
      case NotificationType.success:
        return _NotificationColors(
          backgroundColor: const Color(0xFF4CAF50), // Зелёный
          textColor: Colors.white,
        );
      case NotificationType.error:
        return _NotificationColors(
          backgroundColor: const Color(0xFFF44336), // Красный
          textColor: Colors.white,
        );
      case NotificationType.warning:
        return _NotificationColors(
          backgroundColor: const Color(0xFFFF9800), // Оранжевый
          textColor: Colors.white,
        );
      case NotificationType.info:
        return _NotificationColors(
          backgroundColor: const Color(0xFF2196F3), // Синий
          textColor: Colors.white,
        );
    }
  }

  /// Получить иконку для типа уведомления
  IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.success:
        return Icons.check_circle;
      case NotificationType.error:
        return Icons.error;
      case NotificationType.warning:
        return Icons.warning;
      case NotificationType.info:
        return Icons.info;
    }
  }

  /// Скрыть текущее уведомление
  void hideNotification() {
    _scaffoldMessengerKey?.currentState?.hideCurrentSnackBar();
    state = state.copyWith(currentNotification: null);
  }

  /// Очистить все уведомления
  void clearAll() {
    _scaffoldMessengerKey?.currentState?.clearSnackBars();
    state = const NotificationState();
  }
}

/// Вспомогательный класс для цветов уведомления
class _NotificationColors {
  final Color backgroundColor;
  final Color textColor;

  const _NotificationColors({
    required this.backgroundColor,
    required this.textColor,
  });
}

/// Глобальный провайдер уведомлений
final notificationProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
  return NotificationNotifier();
});

/// Миксин для использования уведомлений в провайдерах
mixin NotificationMixin<T> on StateNotifier<T> {
  /// Показать успешное уведомление
  void showSuccessNotification(
    Ref ref,
    String message, {
    Duration? duration,
  }) {
    ref.read(notificationProvider.notifier).showSuccess(
          message,
          duration: duration ?? const Duration(seconds: 3),
        );
  }

  /// Показать уведомление об ошибке
  void showErrorNotification(
    Ref ref,
    String message, {
    Duration? duration,
  }) {
    ref.read(notificationProvider.notifier).showError(
          message,
          duration: duration ?? const Duration(seconds: 4),
        );
  }

  /// Показать информационное уведомление
  void showInfoNotification(
    Ref ref,
    String message, {
    Duration? duration,
  }) {
    ref.read(notificationProvider.notifier).showInfo(
          message,
          duration: duration ?? const Duration(seconds: 3),
        );
  }

  /// Показать предупреждение
  void showWarningNotification(
    Ref ref,
    String message, {
    Duration? duration,
  }) {
    ref.read(notificationProvider.notifier).showWarning(
          message,
          duration: duration ?? const Duration(seconds: 3),
        );
  }
}
