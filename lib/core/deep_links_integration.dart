// Инструкции по интеграции Deep Links в main.dart
// 
// ВАЖНО: Этот файл содержит пример кода для добавления в main.dart
// Скопируйте необходимые части в ваш основной файл приложения

library;

/*
=================================================================================
1. ДОБАВИТЬ ИМПОРТЫ в main.dart:
=================================================================================

import 'dart:async';
import 'package:uni_links/uni_links.dart';
import 'domain/services/deep_link_service.dart';
import 'presentation/providers/deep_link_provider.dart';

=================================================================================
2. ДОБАВИТЬ ПОЛЯ В _MyAppState:
=================================================================================

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  // ... существующие поля ...
  
  // Deep Links
  StreamSubscription<Uri?>? _linkSubscription;
  final DeepLinkService _deepLinkService = DeepLinkService();

=================================================================================
3. ДОБАВИТЬ В initState():
=================================================================================

@override
void initState() {
  super.initState();
  // ... существующий код ...
  
  // Инициализация deep links
  _initDeepLinks();
}

=================================================================================
4. ДОБАВИТЬ МЕТОД _initDeepLinks():
=================================================================================

void _initDeepLinks() {
  try {
    // Инициализация сервиса
    _deepLinkService.initialize();
    
    // Слушаем входящие ссылки (когда приложение запущено)
    _linkSubscription = linkStream.listen(
      (Uri? link) {
        if (link != null) {
          _handleDeepLink(link);
        }
      },
      onError: (err) {
        AppLogger.e('Deep link error', 'DeepLink', err);
      },
    );
    
    // Проверяем начальную ссылку (при запуске приложения по ссылке)
    getInitialLink().then((link) {
      if (link != null) {
        final uri = Uri.parse(link);
        _handleDeepLink(uri);
      }
    }).catchError((err) {
      AppLogger.e('Failed to get initial link', 'DeepLink', err);
    });
    
    AppLogger.i('Deep links initialized', 'DeepLink');
  } catch (e, stackTrace) {
    AppLogger.e('Failed to initialize deep links', 'DeepLink', e, stackTrace);
  }
}

=================================================================================
5. ДОБАВИТЬ МЕТОД _handleDeepLink():
=================================================================================

Future<void> _handleDeepLink(Uri uri) async {
  AppLogger.i('Deep link received: $uri', 'DeepLink');
  
  try {
    // Обработка приглашения: mvp://invite?code=xxx&chat_id=123
    final inviteData = _deepLinkService.parseInviteLink(uri);
    if (inviteData != null) {
      await _handleInviteDeepLink(inviteData);
      return;
    }
    
    // Обработка прямой ссылки на чат: mvp://chat/123
    final chatId = _deepLinkService.parseChatLink(uri);
    if (chatId != null) {
      _navigateToChat(chatId);
      return;
    }
    
    AppLogger.w('Unknown deep link format: $uri', 'DeepLink');
  } catch (e, stackTrace) {
    AppLogger.e('Failed to handle deep link', 'DeepLink', e, stackTrace);
  }
}

=================================================================================
6. ДОБАВИТЬ МЕТОД _handleInviteDeepLink():
=================================================================================

Future<void> _handleInviteDeepLink(Map<String, String> inviteData) async {
  final code = inviteData['code']!;
  final chatId = inviteData['chat_id'];
  
  AppLogger.i('Processing invite: code=$code, chatId=$chatId', 'DeepLink');
  
  // Показываем loading если есть контекст
  if (navigatorKey.currentContext != null && mounted) {
    showDialog(
      context: navigatorKey.currentContext!,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Присоединение к группе...'),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  try {
    // Присоединяемся к группе
    final inviteHandler = ref.read(inviteHandlerProvider);
    final result = await inviteHandler.joinByInvite(code);
    
    // Закрываем loading
    if (navigatorKey.currentContext != null && mounted) {
      navigatorKey.currentContext!.pop();
    }
    
    if (result.success) {
      // Показываем успех
      if (navigatorKey.currentContext != null && mounted) {
        ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
          SnackBar(
            content: Text(
              result.alreadyMember 
                  ? 'Вы уже участник этой группы'
                  : '✅ Вы успешно присоединились!',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
      
      // Переходим в чат
      if (result.chatId != null) {
        _navigateToChat(result.chatId!);
      }
    } else {
      // Показываем ошибку
      if (navigatorKey.currentContext != null && mounted) {
        ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
          SnackBar(
            content: Text(result.error ?? 'Ошибка присоединения'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  } catch (e, stackTrace) {
    AppLogger.e('Failed to join by invite', 'DeepLink', e, stackTrace);
    
    // Закрываем loading
    if (navigatorKey.currentContext != null && mounted) {
      navigatorKey.currentContext!.pop();
      
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        SnackBar(
          content: Text('Ошибка: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}

=================================================================================
7. ДОБАВИТЬ МЕТОД _navigateToChat():
=================================================================================

void _navigateToChat(String chatId) {
  if (navigatorKey.currentContext != null) {
    // Используем go_router для навигации
    navigatorKey.currentContext!.go('/chat/$chatId');
    
    AppLogger.i('Navigated to chat: $chatId', 'DeepLink');
  }
}

=================================================================================
8. ОБНОВИТЬ dispose():
=================================================================================

@override
void dispose() {
  // ... существующий код ...
  
  // Очищаем deep links
  _linkSubscription?.cancel();
  _deepLinkService.dispose();
  
  super.dispose();
}

=================================================================================
9. ВАЖНО: Убедитесь что navigatorKey глобально доступен:
=================================================================================

// В начале файла main.dart
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// В MaterialApp/MaterialApp.router:
navigatorKey: navigatorKey,

=================================================================================
ГОТОВО! После этого приложение будет обрабатывать deep links:
- mvp://invite?code=xxx&chat_id=123 - приглашения в группы
- mvp://chat/123 - прямые ссылки на чаты
=================================================================================
*/
