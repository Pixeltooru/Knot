import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/screens/auth/login_screen_new.dart';
import 'presentation/screens/auth/register_screen_new.dart';
import 'presentation/screens/main/telegram_main_screen.dart';
import 'presentation/screens/chat/chat_screen.dart';
import 'presentation/screens/contacts/add_contact_screen.dart';
import 'presentation/screens/contacts/add_contact_by_id_screen.dart';
import 'presentation/screens/splash_screen.dart';
import 'presentation/screens/settings/settings_screen.dart';
import 'presentation/screens/settings/sessions_screen.dart';
import 'presentation/screens/settings/profile_edit_screen.dart';
import 'presentation/screens/settings/privacy_settings_screen.dart';
import 'presentation/screens/token_expired_screen.dart';
import 'presentation/screens/account_blocked_screen.dart';
import 'presentation/screens/group/group_invite_screen.dart';
import 'presentation/screens/profile/telegram_profile_screen.dart';
import 'presentation/screens/feed/feed_screen.dart';
import 'presentation/screens/feed/post_detail_screen.dart';
import 'presentation/screens/feed/create_feed_post_screen.dart';
import 'presentation/screens/search/unified_search_screen.dart';
import 'presentation/screens/search/message_search_screen.dart';
import 'presentation/screens/group/create_group_screen.dart';
import 'presentation/screens/chat/create_public_chat_screen.dart';
import 'presentation/screens/call/call_history_screen.dart';
import 'presentation/screens/webview_screen.dart';
import 'presentation/screens/auth/totp_setup_screen.dart';
import 'presentation/screens/auth/totp_management_screen.dart';

import 'core/navigation/navigation_service.dart';
import 'core/utils/logger.dart';

/// Провайдер роутера с улучшенной логикой редиректа
/// ✅ КРИТИЧЕСКОЕ: Используем read вместо watch для предотвращения
/// бесконечного цикла перестроения при изменении authState
final routerProvider = Provider<GoRouter>((ref) {
  // ✅ КРИТИЧЕСКОЕ: НЕ используем watch() - это вызывает перестроение роутера
  // при каждом изменении authState, что приводит к бесконечному циклу
  // Вместо этого читаем состояние только в redirect callback
  
  final router = GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      // ✅ Читаем состояние внутри redirect, а не снаружи
      final container = ProviderScope.containerOf(context);
      final authState = container.read(authProvider);
      
      final isAuth = authState.isAuthenticated;
      final isLoading = authState.isLoading;
      final isBlocked = authState.accountBlocked;
      final path = state.uri.path;
      
      AppLogger.nav('🔄 Navigation: path=$path, isAuth=$isAuth, isLoading=$isLoading, isBlocked=$isBlocked');
      
      // Handle external links
      if (path.startsWith('http://') || path.startsWith('https://')) {
        AppLogger.nav('🌐 External link detected, redirecting to WebView: $path');
        return '/webview?url=${Uri.encodeComponent(path)}&title=${Uri.encodeComponent('External Link')}';
      }
      
      // ✅ КРИТИЧЕСКОЕ: Splash screen сам управляет навигацией
      // Не перенаправляем пока находимся на splash - он сам проверит сессию
      if (path == '/splash') {
        AppLogger.nav('⏳ On splash screen, letting it handle navigation');
        return null;
      }
      
      // ✅ КРИТИЧЕСКОЕ: Если загрузка - не редиректим, ждем завершения
      if (isLoading) {
        AppLogger.nav('⏳ Auth loading, staying on current route');
        return null;
      }
      
      // ✅ Если аккаунт заблокирован - показываем экран блокировки
      if (isBlocked && path != '/account-blocked') {
        AppLogger.nav('🚫 Account is blocked, redirecting to account-blocked screen');
        return '/account-blocked';
      }
      
      // ✅ Если авторизован и не заблокирован
      if (isAuth && !isBlocked) {
        // Если пытается зайти на экран авторизации - перенаправляем на hello (главный экран)
        if (path == '/' || path == '/login' || path == '/register') {
          AppLogger.nav('✅ User authenticated, redirecting from $path to hello');
          return '/hello';
        }
        // Остальные страницы доступны
        return null;
      }
      
      // ✅ Если не авторизован - может открыть только публичные страницы
      if (!isAuth) {
        final publicPages = ['/', '/login', '/register', '/onboarding', '/splash', '/token-expired'];
        
        if (!publicPages.contains(path)) {
          return '/login';
        }
        
        // Публичные страницы доступны
        return null;
      }
      
      AppLogger.nav('✅ No redirect needed for path: $path');
      return null;
    },
    routes: [
      // Root redirects to splash which handles initial routing
      GoRoute(
        path: '/',
        redirect: (context, state) => '/splash',
      ),
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreenNew(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreenNew(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const TelegramMainScreen(),
      ),

      GoRoute(
        path: '/feed',
        builder: (context, state) => const FeedScreen(),
      ),
      GoRoute(
        path: '/feed/create',
        builder: (context, state) => const CreateFeedPostScreen(),
      ),
      GoRoute(
        path: '/feed/post/:postId',
        builder: (context, state) {
          final postId = state.pathParameters['postId'] ?? '';
          return PostDetailScreen(postId: postId);
        },
      ),
      // Маршрут для комментариев поста
      GoRoute(
        path: '/post/:postId/comments',
        builder: (context, state) {
          final postId = state.pathParameters['postId'] ?? '';
          return PostDetailScreen(postId: postId);
        },
      ),
      GoRoute(
        path: '/add-contact',
        builder: (context, state) => const AddContactScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const UnifiedSearchScreen(),
      ),
      GoRoute(
        path: '/create-group',
        builder: (context, state) => const CreateGroupScreen(),
      ),
      GoRoute(
        path: '/create-public-chat',
        builder: (context, state) => const CreatePublicChatScreen(),
      ),
      GoRoute(
        path: '/search-contacts',
        builder: (context, state) => const AddContactByIdScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileEditScreen(),
      ),
      GoRoute(
        path: '/chat/:chatId',
        builder: (context, state) {
          final chatId = state.pathParameters['chatId']!;
          final chatName = state.uri.queryParameters['name'] ?? '';
          final isGroup = state.uri.queryParameters['group'] == 'true';
          return ChatScreen(
            chatId: chatId,
            chatName: chatName,
            isGroup: isGroup,
          );
        },
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/settings/privacy',
        builder: (context, state) => const PrivacySettingsScreen(),
      ),
      GoRoute(
        path: '/settings/sessions',
        builder: (context, state) => const SessionsScreen(),
      ),
      GoRoute(
        path: '/create-group',
        builder: (context, state) => const CreateGroupScreen(),
      ),
      GoRoute(
        path: '/create-public-chat',
        builder: (context, state) => const CreatePublicChatScreen(),
      ),
      GoRoute(
        path: '/message-search',
        builder: (context, state) => const MessageSearchScreen(),
      ),
      GoRoute(
        path: '/call-history',
        builder: (context, state) => const CallHistoryScreen(),
      ),
 
      GoRoute(
        path: '/token-expired',
        builder: (context, state) {
          final errorCode = state.uri.queryParameters['code'] ?? '401';
          final errorMessage = state.uri.queryParameters['message'] ?? 'Token verification failed';
          return TokenExpiredScreen(
            errorCode: errorCode,
            errorMessage: errorMessage,
          );
        },
      ),
      // ✅ Экран блокировки аккаунта
      GoRoute(
        path: '/account-blocked',
        builder: (context, state) => const AccountBlockedScreen(),
      ),
      // TOTP маршруты
      GoRoute(
        path: '/totp/setup',
        builder: (context, state) => const TOTPSetupScreen(),
      ),
      GoRoute(
        path: '/totp/management',
        builder: (context, state) => const TOTPManagementScreen(),
      ),
      

      // ========== DEEP LINK ROUTES ==========
      
      /// Приглашение в группу: /group/invite?code=...
      GoRoute(
        path: '/group/invite',
        builder: (context, state) {
          final code = state.uri.queryParameters['code'] ?? '';
          return GroupInviteScreen(inviteCode: code);
        },
      ),
      
      /// Открытие группы: /group/:groupId
      GoRoute(
        path: '/group/:groupId',
        builder: (context, state) {
          final groupId = state.pathParameters['groupId']!;
          return ChatScreen(
            chatId: groupId,
            chatName: state.uri.queryParameters['name'] ?? 'Group',
            isGroup: true,
          );
        },
      ),
      
      /// Открытие профиля: /profile/:userId
      GoRoute(
        path: '/profile/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          return TelegramProfileScreen(userId: userId);
        },
      ),
      
      // ========== WEBVIEW FALLBACK ==========
      /// Открывает внешние ссылки в WebView
      /// Используется как fallback для неизвестных маршрутов
      GoRoute(
        path: '/webview',
        builder: (context, state) {
          final url = state.uri.queryParameters['url'] ?? '';
          final title = state.uri.queryParameters['title'] ?? 'WebView';
          return WebViewScreen(url: url, title: title);
        },
      ),
    ],
    // Handle unknown routes
    errorBuilder: (context, state) {
      final location = state.uri.toString();
      AppLogger.nav('❌ Unknown route: $location');
      
      // If it's an external link, open in WebView
      if (location.startsWith('http://') || location.startsWith('https://')) {
        return WebViewScreen(url: location, title: 'External Link');
      }
      
      // Show 404 page with navigation options
      return Scaffold(
        appBar: AppBar(
          title: const Text('Страница не найдена'),
          backgroundColor: Theme.of(context).colorScheme.surface,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 80,
                  color: Colors.red,
                ),
                const SizedBox(height: 16),
                Text(
                  'Страница не найдена',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Запрошенная страница не существует: $location',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: () => context.go('/home'),
                      child: const Text('На главную'),
                    ),
                    const SizedBox(width: 16),
                    TextButton(
                      onPressed: () => context.pop(),
                      child: const Text('Назад'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  
  // Устанавливаем роутер в NavigationService для глобального доступа
  NavigationService().setRouter(router);
  
  return router;
});
