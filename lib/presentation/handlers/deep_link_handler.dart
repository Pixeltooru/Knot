import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:app_links/app_links.dart';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';

import '../../core/utils/logger.dart';

/// Обработчик deep links для приложения MVP
/// Поддерживает:
/// - https://httpapi.pixeltoo.ru/add/group/{code}
/// - https://httpapi.pixeltoo.ru/invite/{code}
/// - https://httpapi.pixeltoo.ru/chat/{userId}
/// - https://httpapi.pixeltoo.ru/profile/{userId}
/// - https://pixeltoo.ru/* (WebView fallback)
class DeepLinkHandler {
  static final DeepLinkHandler _instance = DeepLinkHandler._internal();
  
  factory DeepLinkHandler() {
    return _instance;
  }
  
  DeepLinkHandler._internal();
  
  late AppLinks _appLinks;
  StreamSubscription? _deepLinkSubscription;
  final _deepLinkController = StreamController<String>.broadcast();
  
  Stream<String> get deepLinkStream => _deepLinkController.stream;
  
  /// Инициализация слушателя deep links
  void initialize() {
    AppLogger.lifecycle('🔗 Initializing deep link handler');
    _appLinks = AppLinks();
    _listenToDeepLinks();
  }
  
  /// Слушаем входящие deep links
  void _listenToDeepLinks() {
    _deepLinkSubscription = _appLinks.uriLinkStream.listen(
      (Uri uri) {
        final link = uri.toString();
        AppLogger.d('🔗 Deep link received: $link', 'DeepLink');
        _deepLinkController.add(link);
      },
      onError: (err) {
        AppLogger.e('❌ Deep link error', 'DeepLink', err);
      },
    );
  }
  
  /// Обработка deep link и навигация
  Future<void> handleDeepLink(String link, GoRouter router, WidgetRef ref) async {
    try {
      AppLogger.d('🔗 Processing deep link: $link', 'DeepLink');
      
      final uri = Uri.parse(link);
      
      // Обработка только https:// ссылок (Android поддерживает только https для app linking)
      if (uri.scheme == 'https') {
        await _handleHttpsDeepLink(uri, router, ref);
        return;
      }
      
      AppLogger.w('⚠️ Unknown deep link scheme: ${uri.scheme}', 'DeepLink');
    } catch (e) {
      AppLogger.e('❌ Error handling deep link', 'DeepLink', e);
      _showErrorDialog('Ошибка обработки ссылки', e.toString());
    }
  }
  
  /// Обработка https:// ссылок
  Future<void> _handleHttpsDeepLink(Uri uri, GoRouter router, WidgetRef ref) async {
    final host = uri.host;
    final path = uri.path;
    
    AppLogger.d('🔗 HTTPS deep link: host=$host, path=$path', 'DeepLink');
    
    // https://httpapi.pixeltoo.ru/*
    if (host == 'httpapi.pixeltoo.ru') {
      if (path.startsWith('/add/group/')) {
        // https://httpapi.pixeltoo.ru/add/group/{code}
        final code = path.replaceFirst('/add/group/', '');
        if (code.isNotEmpty) {
          AppLogger.i('✅ Processing group invite code: $code', 'DeepLink');
          router.go('/group/invite', extra: {'code': code});
        } else {
          _showErrorDialog('Ошибка', 'Код приглашения не найден');
        }
      } else if (path.startsWith('/invite/')) {
        // https://httpapi.pixeltoo.ru/invite/{code}
        final code = path.replaceFirst('/invite/', '');
        if (code.isNotEmpty) {
          AppLogger.i('✅ Processing invite code: $code', 'DeepLink');
          router.go('/group/invite', extra: {'code': code});
        } else {
          _showErrorDialog('Ошибка', 'Код приглашения не найден');
        }
      } else if (path.startsWith('/chat/')) {
        // https://httpapi.pixeltoo.ru/chat/{userId}
        final userId = path.replaceFirst('/chat/', '');
        if (userId.isNotEmpty) {
          AppLogger.i('✅ Opening chat with user: $userId', 'DeepLink');
          router.go('/chat/$userId');
        } else {
          _showErrorDialog('Ошибка', 'ID пользователя не найден');
        }
      } else if (path.startsWith('/profile/')) {
        // https://httpapi.pixeltoo.ru/profile/{userId}
        final userId = path.replaceFirst('/profile/', '');
        if (userId.isNotEmpty) {
          AppLogger.i('✅ Opening profile: $userId', 'DeepLink');
          router.go('/profile/$userId');
        } else {
          _showErrorDialog('Ошибка', 'ID пользователя не найден');
        }
      } else {
        // Неизвестный путь - открываем в WebView
        AppLogger.w('⚠️ Unknown path on httpapi.pixeltoo.ru: $path', 'DeepLink');
        await _openInWebView(uri.toString());
      }
      return;
    }
    
    // https://pixeltoo.ru/* - открываем в WebView
    if (host == 'pixeltoo.ru' || host.endsWith('.pixeltoo.ru')) {
      AppLogger.i('🌐 Opening URL in WebView: ${uri.toString()}', 'DeepLink');
      await _openInWebView(uri.toString());
      return;
    }
    
    // Неизвестный хост - открываем в WebView
    AppLogger.w('⚠️ Unknown HTTPS host: $host', 'DeepLink');
    await _openInWebView(uri.toString());
  }
  
  /// Открытие ссылки в WebView или новом окне
  Future<void> _openInWebView(String url) async {
    try {
      AppLogger.i('🌐 Opening in WebView/external browser: $url', 'DeepLink');
      
      // На веб-платформе открываем в новой вкладке, иначе в WebView
      final launchMode = kIsWeb ? LaunchMode.externalApplication : LaunchMode.inAppWebView;
      
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(
          Uri.parse(url),
          mode: launchMode,
        );
      } else {
        _showErrorDialog('Ошибка', 'Не удалось открыть ссылку');
      }
    } catch (e) {
      AppLogger.e('❌ Error opening WebView/browser', 'DeepLink', e);
      _showErrorDialog('Ошибка', 'Не удалось открыть ссылку: $e');
    }
  }
  
  /// Показать диалог ошибки
  void _showErrorDialog(String title, String message) {
    AppLogger.w('⚠️ $title: $message', 'DeepLink');
    // Диалог будет показан через контекст приложения
    // Это можно улучшить, добавив контекст в параметры
  }
  
  /// Очистка ресурсов
  void dispose() {
    AppLogger.lifecycle('🔗 Disposing deep link handler');
    _deepLinkSubscription?.cancel();
    _deepLinkController.close();
  }
}

/// Провайдер для DeepLinkHandler
final deepLinkHandlerProvider = Provider<DeepLinkHandler>((ref) {
  final handler = DeepLinkHandler();
  handler.initialize();
  
  ref.onDispose(() {
    handler.dispose();
  });
  
  return handler;
});
