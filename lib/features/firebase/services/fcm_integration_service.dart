import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/logger.dart';
import '../../../core/api/avatar_cache_service.dart';
import '../../../presentation/providers/contact_provider.dart';
import '../../../presentation/providers/call_provider.dart';
import '../../../presentation/providers/avatar_provider.dart';
import '../../../core/di/service_locator.dart';
import 'firebase_service.dart';

/// ✅ FCM Integration Service
/// Интегрирует FCM callbacks с провайдерами приложения
class FCMIntegrationService {
  static final FCMIntegrationService _instance = FCMIntegrationService._internal();
  factory FCMIntegrationService() => _instance;
  FCMIntegrationService._internal();
  
  bool _isInitialized = false;
  WidgetRef? _ref;
  
  /// Инициализация интеграции FCM с провайдерами
  Future<void> initialize(WidgetRef ref) async {
    if (_isInitialized) {
      AppLogger.d('FCMIntegrationService already initialized', 'FCMIntegration');
      return;
    }
    
    _ref = ref;
    
    try {
      AppLogger.i('🔥 [FCM] Initializing FCM integration with providers...', 'FCMIntegration');
      
      // ✅ Callback для обновления аватарок
      FirebaseService.setOnAvatarUpdateCallback(_handleAvatarUpdate);
      
      // ✅ Callback для новых подписок
      FirebaseService.setOnSubscriptionCallback(_handleNewSubscription);
      
      // ✅ Callback для входящих звонков
      FirebaseService.setOnIncomingCallCallback(_handleIncomingCall);
      
      // ✅ Callback для завершения звонка
      FirebaseService.setOnCallEndedCallback(_handleCallEnded);
      
      // ✅ Callback для обновления приложения
      FirebaseService.setOnAppUpdateCallback(_handleAppUpdate);
      
      // ✅ Callback для обновления сервера
      FirebaseService.setOnServerUpdateCallback(_handleServerUpdate);
      
      // ✅ Callback для обновления ключей
      FirebaseService.setOnKeyUpdateCallback(_handleKeyUpdate);
      
      // ✅ Callback для новых сообщений
      FirebaseService.setOnNewMessageCallback(_handleNewMessage);
      
      _isInitialized = true;
      AppLogger.i('✅ [FCM] FCM integration initialized successfully', 'FCMIntegration');
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Failed to initialize FCM integration', 'FCMIntegration', e, stackTrace);
    }
  }
  
  /// Обработка обновления аватарки
  Future<void> _handleAvatarUpdate(String userId, String avatarUrl, String? avatarHash) async {
    AppLogger.i('📷 [FCM] Avatar update received for user $userId', 'FCMIntegration');
    
    try {
      // ✅ ИСПРАВЛЕНО: Используем AvatarCacheService с правильными методами
      final avatarCache = AvatarCacheService();
      await avatarCache.initialize();
      await avatarCache.invalidateAvatar(userId);
      
      AppLogger.i('✅ [FCM] Avatar cache invalidated for $userId', 'FCMIntegration');
      
      // ✅ ИСПРАВЛЕНО: Используем AvatarCacheNotifier для загрузки нового аватара
      if (_ref != null) {
        try {
          // Загружаем новый аватар через AvatarCacheNotifier
          await _ref!.read(avatarCacheProvider.notifier).getAvatar(userId, forceRefresh: true);
          AppLogger.i('✅ [FCM] Avatar reloaded for $userId', 'FCMIntegration');
        } catch (e) {
          AppLogger.w('⚠️ [FCM] Failed to reload avatar: $e', 'FCMIntegration');
        }
        
        try {
          // ✅ ИСПРАВЛЕНО: Используем loadContacts() вместо refreshContacts()
          await _ref!.read(contactsProvider.notifier).loadContacts();
        } catch (e) {
          AppLogger.w('⚠️ [FCM] Failed to refresh contacts: $e', 'FCMIntegration');
        }
      }
    } catch (e) {
      AppLogger.e('❌ [FCM] Failed to handle avatar update', 'FCMIntegration', e);
    }
  }
  
  /// Обработка новой подписки
  Future<void> _handleNewSubscription(Map<String, dynamic> data) async {
    final subscriberName = data['subscriber_name'] as String?;
    final subscriptionType = data['subscription_type'] as String? ?? 'new_request';
    
    AppLogger.i('👥 [FCM] Subscription notification: $subscriberName ($subscriptionType)', 'FCMIntegration');
    
    try {
      if (_ref != null) {
        // ✅ ИСПРАВЛЕНО: Используем loadContacts() вместо refreshContacts()
        await _ref!.read(contactsProvider.notifier).loadContacts();
        await _ref!.read(contactsProvider.notifier).loadPendingRequests();
        
        AppLogger.i('✅ [FCM] Contacts and pending requests reloaded', 'FCMIntegration');
      }
    } catch (e) {
      AppLogger.e('❌ [FCM] Failed to handle subscription', 'FCMIntegration', e);
    }
  }
  
  /// Обработка входящего звонка (через FCM data message)
  /// Примечание: Основная обработка звонков идет через WebSocket,
  /// FCM используется только для пробуждения приложения в фоне
  Future<void> _handleIncomingCall(String? callerId, String? callerName, String? callId, String? callType) async {
    AppLogger.i('📞 [FCM] Incoming call from $callerName (callId=$callId, type=$callType)', 'FCMIntegration');
    
    // ✅ FCM только пробуждает приложение
    // Реальная обработка звонка происходит через WebSocket call_signal
    // который вызывает _handleIncomingCall в CallNotifier
    
    // Здесь мы можем только логировать, что FCM доставил уведомление
    AppLogger.i('📞 [FCM] Call notification delivered, waiting for WebSocket signal', 'FCMIntegration');
  }
  
  /// Обработка завершения звонка
  Future<void> _handleCallEnded(String? callId, String? endReason) async {
    AppLogger.i('📞 [FCM] Call ended: callId=$callId, reason=$endReason', 'FCMIntegration');
    
    try {
      if (_ref != null) {
        // ✅ ИСПРАВЛЕНО: Используем endCall() с правильным параметром
        CallEndReason reason = CallEndReason.normal;
        if (endReason == 'rejected') {
          reason = CallEndReason.rejected;
        } else if (endReason == 'busy') {
          reason = CallEndReason.busy;
        } else if (endReason == 'timeout') {
          reason = CallEndReason.timeout;
        } else if (endReason == 'cancelled') {
          reason = CallEndReason.cancelled;
        } else if (endReason == 'network_error') {
          reason = CallEndReason.networkError;
        }
        
        await _ref!.read(callProvider.notifier).endCall(reason: reason);
        AppLogger.i('✅ [FCM] Call ended via FCM', 'FCMIntegration');
      }
    } catch (e) {
      AppLogger.e('❌ [FCM] Failed to handle call ended', 'FCMIntegration', e);
    }
  }
  
  /// Обработка обновления приложения
  Future<void> _handleAppUpdate(String? version, String? updateUrl, bool isMandatory, String? changelog) async {
    AppLogger.i('📱 [FCM] App update available: v$version (mandatory=$isMandatory)', 'FCMIntegration');

    try {
      final navigationService = _ref!.read(navigationServiceProvider);
      navigationService.showUpdateDialog(
        title: 'Обновление приложения',
        content: 'Доступна новая версия приложения v$version. ${isMandatory ? 'Пожалуйста, обновитесь для продолжения использования.' : 'Рекомендуется обновиться для получения новых функций и исправлений.'}',
        updateUrl: updateUrl,
        changelog: changelog,
        isMandatory: isMandatory,
      );
      AppLogger.i('📱 [FCM] Update dialog shown (mandatory=$isMandatory)', 'FCMIntegration');
    } catch (e) {
      AppLogger.e('❌ [FCM] Failed to show update dialog', 'FCMIntegration', e);
    }
  }
  
  /// Обработка обновления сервера
  Future<void> _handleServerUpdate(String? serverVersion, String? maintenanceStart, String? maintenanceEnd, String? message) async {
    AppLogger.i('🖥️ [FCM] Server update: v$serverVersion', 'FCMIntegration');
    
    if (message != null) {
      AppLogger.i('🖥️ [FCM] Server message: $message', 'FCMIntegration');
    }
    
    if (maintenanceStart != null && maintenanceEnd != null) {
      final notificationService = _ref!.read(notificationServiceProvider);
      notificationService.showNotification(
        title: 'Техническое обслуживание',
        body: 'Сервер будет недоступен с $maintenanceStart до $maintenanceEnd. Спасибо за понимание.',
      );
      AppLogger.i('🖥️ [FCM] Maintenance notification shown', 'FCMIntegration');
    }
  }
  
  /// Обработка обновления ключа
  Future<void> _handleKeyUpdate(String? userId, int keyVersion) async {
    
    // Здесь можно добавить дополнительную логику если нужно
  }
  
  /// Обработка нового сообщения
  Future<void> _handleNewMessage(Map<String, dynamic> data) async {
    final senderName = data['sender_name'] as String?;
    final chatId = data['chat_id'] as String?;
    
    AppLogger.i('💬 [FCM] New message from $senderName (chatId=$chatId)', 'FCMIntegration');
    
    // Сообщения обрабатываются через NativeNotificationService в FirebaseService
    // Здесь можно добавить дополнительную логику если нужно
  }
  
  /// Освобождение ресурсов
  void dispose() {
    _ref = null;
    _isInitialized = false;
  }
}

/// Глобальный экземпляр FCM Integration Service
final fcmIntegrationService = FCMIntegrationService();