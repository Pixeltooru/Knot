import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/utils/logger.dart';
import '../features/notifications/services/native_notification_service.dart';
import '../features/firebase/services/firebase_service.dart';
import 'fcm_handler.dart';
// import '../core/di/service_locator.dart'; // TODO: Use when implementing navigation callbacks

/// Сервис интеграции уведомлений
/// Связывает FCM, Native Notifications и навигацию
class NotificationIntegrationService {
  static final NotificationIntegrationService _instance = NotificationIntegrationService._internal();
  factory NotificationIntegrationService() => _instance;
  NotificationIntegrationService._internal();
  
  bool _isInitialized = false;
  
  /// Инициализировать интеграцию уведомлений
  Future<void> initialize(WidgetRef ref) async {
    if (_isInitialized) return;
    
    try {
      AppLogger.i('🔔 [INTEGRATION] Initializing notification integration...', 'NotificationIntegration');
      
      // 1. Инициализируем Native Notification Service
      final nativeNotificationService = NativeNotificationService();
      await nativeNotificationService.initialize();
      
      // 2. Настраиваем callback'и для обработки действий уведомлений
      // TODO: Implement notification callbacks when needed
      // nativeNotificationService.setNavigationCallback(_handleNavigateToChat);
      // nativeNotificationService.setMarkAsReadCallback(_handleMarkAsRead);
      // nativeNotificationService.setReplyCallback(_handleReply);
      
      // 3. Инициализируем FCM Handler
      await fcmHandler.initialize(ref);
      
      // 4. Настраиваем Firebase Service callbacks
      FirebaseService.setOnNewMessageCallback(_handleNewMessageFromFirebase);
      
      _isInitialized = true;
      AppLogger.i('✅ [INTEGRATION] Notification integration initialized', 'NotificationIntegration');
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ [INTEGRATION] Failed to initialize notification integration', 'NotificationIntegration', e, stackTrace);
    }
  }
  
  /// Обработка навигации к чату из уведомления
  // void _handleNavigateToChat(String chatId, String? chatName) {
  //   try {
  //     AppLogger.i('🔔 [INTEGRATION] Navigate to chat: $chatId', 'NotificationIntegration');
  //     
  //     // Используем navigation service для перехода к чату
  //     final navigationService = serviceLocator.navigationService;
  //     navigationService.navigateToChat(chatId: chatId);
  //     
  //   } catch (e, stackTrace) {
  //     AppLogger.e('❌ [INTEGRATION] Error navigating to chat', 'NotificationIntegration', e, stackTrace);
  //   }
  // }
  
  // TODO: Implement callback handlers when needed
  /// Обработка отметки сообщения как прочитанного
  // void _handleMarkAsRead(String messageId, String chatId) {
  //   try {
  //     AppLogger.i('🔔 [INTEGRATION] Mark as read: messageId=$messageId, chatId=$chatId', 'NotificationIntegration');
  //     
  //     // Используем FCM Handler для отметки сообщения
  //     fcmHandler.markMessagesAsRead([messageId]);
  //     
  //   } catch (e, stackTrace) {
  //     AppLogger.e('❌ [INTEGRATION] Error marking message as read', 'NotificationIntegration', e, stackTrace);
  //   }
  // }
  
  /// Обработка ответа на сообщение
  // void _handleReply(String chatId, String? chatName) {
  //   try {
  //     AppLogger.i('🔔 [INTEGRATION] Reply to chat: $chatId', 'NotificationIntegration');
  //     
  //     // Открываем чат для ответа
  //     _handleNavigateToChat(chatId, chatName);
  //     
  //   } catch (e, stackTrace) {
  //     AppLogger.e('❌ [INTEGRATION] Error handling reply', 'NotificationIntegration', e, stackTrace);
  //   }
  // }
  
  /// Обработка нового сообщения от Firebase Service
  void _handleNewMessageFromFirebase(Map<String, dynamic> data) {
    try {
      AppLogger.i('🔔 [INTEGRATION] New message from Firebase: ${data['deep_link']}', 'NotificationIntegration');
      
      // Firebase Service уже обработал сообщение и показал нативное уведомление
      // Здесь можно добавить дополнительную логику если нужно
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ [INTEGRATION] Error handling new message from Firebase', 'NotificationIntegration', e, stackTrace);
    }
  }
  
  /// Проверить статус инициализации
  bool get isInitialized => _isInitialized;
}

/// Provider для сервиса интеграции уведомлений
final notificationIntegrationServiceProvider = Provider<NotificationIntegrationService>((ref) {
  return NotificationIntegrationService();
});