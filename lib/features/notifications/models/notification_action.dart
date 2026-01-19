/// Модель для действий в уведомлениях
class NotificationAction {
  final String id;
  final String title;
  final String? icon;
  
  const NotificationAction({
    required this.id,
    required this.title,
    this.icon,
  });
}

/// Предопределенные действия для уведомлений
class NotificationActions {
  static const reply = NotificationAction(
    id: 'reply',
    title: 'Ответить',
    icon: 'reply_icon',
  );
  
  static const markRead = NotificationAction(
    id: 'mark_read',
    title: 'Прочитано',
    icon: 'check_icon',
  );
}