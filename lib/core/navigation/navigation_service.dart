import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Глобальный сервис навигации для использования вне контекста виджетов
class NavigationService {
  static final NavigationService _instance = NavigationService._internal();
  factory NavigationService() => _instance;
  NavigationService._internal();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  GoRouter? _router;

  /// Установить router для навигации
  void setRouter(GoRouter router) {
    _router = router;
  }

  /// Перейти к чату
  void navigateToChat({
    required String chatId,
    String? chatName,
    bool isGroup = false,
  }) {
    if (_router == null) return;
    
    final name = chatName ?? 'Чат';
    _router!.push(
      '/chat/$chatId?name=${Uri.encodeComponent(name)}&group=$isGroup',
    );
  }

  /// Перейти на главный экран
  void navigateToHome() {
    if (_router == null) return;
    _router!.go('/home');
  }

  /// Перейти на экран авторизации
  void navigateToLogin() {
    if (_router == null) return;
    _router!.go('/login');
  }

  /// Перейти на экран настроек
  void navigateToSettings() {
    if (_router == null) return;
    _router!.push('/settings');
  }

  /// Вернуться назад
  void goBack() {
    if (_router == null) return;
    _router!.pop();
  }

  /// Показать диалог обновления приложения
  void showUpdateDialog({
    required String title,
    required String content,
    String? updateUrl,
    String? changelog,
    bool isMandatory = false,
  }) {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    showDialog(
      context: context,
      barrierDismissible: !isMandatory, // Нельзя закрыть диалог если обновление обязательное
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(content),
            if (changelog != null && changelog.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Что нового:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(changelog),
            ],
          ],
        ),
        actions: [
          if (!isMandatory)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Позже'),
            ),
          ElevatedButton(
            onPressed: () async {
              if (updateUrl != null && updateUrl.isNotEmpty) {
                try {
                  final uri = Uri.parse(updateUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                } catch (e) {
                  // Ошибка открытия URL - просто игнорируем, так как диалог закроется
                }
              }
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
            child: const Text('Обновить'),
          ),
        ],
      ),
    );
  }

  /// Показать диалог сброса сессии шифрования
  void showSessionResetDialog({
    required String chatId,
    required int skippedMessages,
    required VoidCallback onReset,
  }) {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('Проблемы с шифрованием'),
        content: Text(
          'Не удалось расшифровать $skippedMessages сообщений в этом чате. '
          'Возможно, ключи шифрования устарели или повреждены.\n\n'
          'Рекомендуется сбросить сессию шифрования для этого чата. '
          'Это очистит историю сообщений и позволит начать новую сессию.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              onReset();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Сбросить сессию'),
          ),
        ],
      ),
    );
  }
}
