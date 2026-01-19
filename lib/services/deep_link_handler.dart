import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/utils/logger.dart';
import '../core/di/service_locator.dart';
import '../core/navigation/navigation_service.dart';

/// Deep Link Handler для обработки knot:// схемы
/// Упрощенная версия без uni_links - обработка через FCM
class DeepLinkHandler {
  static final DeepLinkHandler _instance = DeepLinkHandler._internal();
  factory DeepLinkHandler() => _instance;
  DeepLinkHandler._internal();
  
  bool _isInitialized = false;
  
  /// Инициализация deep link handler
  Future<void> initialize(WidgetRef ref) async {
    if (_isInitialized) return;
    
    try {
      AppLogger.i('🔗 [DeepLink] Initializing Deep Link Handler...', 'DeepLinkHandler');
      
      // Инициализация завершена - deep links будут обрабатываться через FCM
      _isInitialized = true;
      AppLogger.i('✅ [DeepLink] Deep Link Handler initialized', 'DeepLinkHandler');
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ [DeepLink] Failed to initialize', 'DeepLinkHandler', e, stackTrace);
    }
  }
  
  /// Обработка deep link из FCM или других источников
  Future<void> handleDeepLink(String deepLinkUrl) async {
    AppLogger.i('🔗 [DeepLink] Received: $deepLinkUrl', 'DeepLinkHandler');
    
    try {
      final uri = Uri.tryParse(deepLinkUrl);
      if (uri == null) {
        AppLogger.w('⚠️ [DeepLink] Invalid URL: $deepLinkUrl', 'DeepLinkHandler');
        return;
      }
      
      // ✅ Проверяем схему
      if (uri.scheme != 'knot') {
        AppLogger.w('⚠️ [DeepLink] Unsupported scheme: ${uri.scheme}', 'DeepLinkHandler');
        return;
      }
      
      // ✅ Обрабатываем разные типы deep links
      switch (uri.host) {
        case 'chat':
          await _handleChatLink(uri);
          break;
        case 'invite':
          await _handleInviteLink(uri);
          break;
        default:
          AppLogger.w('⚠️ [DeepLink] Unknown host: ${uri.host}', 'DeepLinkHandler');
      }
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ [DeepLink] Error handling deep link', 'DeepLinkHandler', e, stackTrace);
    }
  }
  
  /// Обработка ссылки на чат: knot://chat/12345678
  Future<void> _handleChatLink(Uri uri) async {
    if (uri.pathSegments.isEmpty) {
      AppLogger.w('⚠️ [DeepLink] Chat link missing chat ID', 'DeepLinkHandler');
      return;
    }
    
    final chatId = uri.pathSegments.first;
    AppLogger.i('🔗 [DeepLink] Chat link: $chatId', 'DeepLinkHandler');
    
    try {
      // ✅ Навигация к чату
      final navigationService = serviceLocator.navigationService;
      navigationService.navigateToChat(chatId: chatId);
      AppLogger.i('✅ [DeepLink] Navigated to chat: $chatId', 'DeepLinkHandler');
    } catch (e, stackTrace) {
      AppLogger.e('❌ [DeepLink] Failed to navigate to chat', 'DeepLinkHandler', e, stackTrace);
    }
  }
  
  /// Обработка ссылки-приглашения: knot://invite?code=xxx
  Future<void> _handleInviteLink(Uri uri) async {
    final code = uri.queryParameters['code'];
    
    AppLogger.i('🔗 [DeepLink] Invite link: code=$code', 'DeepLinkHandler');
    
    if (code == null) {
      AppLogger.w('⚠️ [DeepLink] Invite link missing code', 'DeepLinkHandler');
      return;
    }
    
    try {
      AppLogger.i('🔗 [DeepLink] Processing invite code: $code', 'DeepLinkHandler');
      
      // Проверяем валидность кода приглашения
      if (code.length < 8) {
        AppLogger.w('⚠️ [DeepLink] Invalid invite code format', 'DeepLinkHandler');
        return;
      }
      
      // Получаем контейнер для доступа к провайдерам
      final container = ProviderContainer();
      
      // Показываем диалог подтверждения приглашения
      final context = NavigationService().navigatorKey.currentContext;
      if (context != null) {
        final shouldAccept = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Приглашение'),
            content: Text('Вы получили приглашение с кодом: $code\n\nПринять приглашение?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Отклонить'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Принять'),
              ),
            ],
          ),
        );
        
        if (shouldAccept == true) {
          // Обрабатываем принятие приглашения
          await _processInviteAcceptance(code, container);
        }
      }
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ [DeepLink] Failed to process invite', 'DeepLinkHandler', e, stackTrace);
    }
  }
  
  /// Обработка принятия приглашения
  Future<void> _processInviteAcceptance(String code, ProviderContainer container) async {
    try {
      AppLogger.i('✅ [DeepLink] Processing invite acceptance: $code', 'DeepLinkHandler');
      
      // Здесь должна быть логика отправки запроса на сервер для обработки приглашения
      // Пока что сохраняем код приглашения в локальном хранилище
      final storageService = container.read(storageServiceProvider);
      await storageService.saveData('pending_invite_code', code);
      
      // Уведомляем пользователя об успешном принятии
      final context = NavigationService().navigatorKey.currentContext;
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Приглашение принято! Код: $code'),
            backgroundColor: Colors.green,
          ),
        );
      }
      
      AppLogger.i('✅ [DeepLink] Invite accepted and saved', 'DeepLinkHandler');
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ [DeepLink] Failed to process invite acceptance', 'DeepLinkHandler', e, stackTrace);
      
      final context = NavigationService().navigatorKey.currentContext;
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ошибка при обработке приглашения'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  /// Освобождение ресурсов
  void dispose() {
    _isInitialized = false;
    AppLogger.i('🔗 [DeepLink] Deep Link Handler disposed', 'DeepLinkHandler');
  }
}

final deepLinkHandler = DeepLinkHandler();