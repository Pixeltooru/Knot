import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/logger.dart';
import '../features/firebase/services/firebase_service.dart';
import '../presentation/providers/auth_provider.dart';
import '../core/di/service_locator.dart';

/// FCM Handler для обработки data-only messages без показа уведомлений
class FCMHandler {
  static final FCMHandler _instance = FCMHandler._internal();
  factory FCMHandler() => _instance;
  FCMHandler._internal();
  
  bool _isInitialized = false;
  WidgetRef? _ref;
  
  Future<void> initialize(WidgetRef ref) async {
    if (_isInitialized) return;
    _ref = ref;
    
    try {
      AppLogger.i('🔥 [FCM] Initializing FCM Handler...', 'FCMHandler');
      FirebaseService.setOnNewMessageCallback(_handleNewMessage);
      await _checkPendingDeepLink();
      _isInitialized = true;
      AppLogger.i('✅ [FCM] FCM Handler initialized', 'FCMHandler');
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Failed to initialize', 'FCMHandler', e, stackTrace);
    }
  }
  
  Future<void> _handleNewMessage(Map<String, dynamic> data) async {
    final deepLink = data['deep_link'] as String?;
    AppLogger.i('📬 [FCM] New message: deepLink=$deepLink', 'FCMHandler');
    
    if (deepLink != null) {
      await _savePendingDeepLink(deepLink);
      await _processDeepLink(deepLink);
    }
  }
  
  Future<void> _checkPendingDeepLink() async {
    try {
      final firebasePendingLink = FirebaseService.consumePendingDeepLink();
      if (firebasePendingLink != null) {
        await _processDeepLink(firebasePendingLink);
        return;
      }
      
      final prefs = await SharedPreferences.getInstance();
      final savedPendingLink = prefs.getString('pending_deep_link');
      if (savedPendingLink != null) {
        await prefs.remove('pending_deep_link');
        await _processDeepLink(savedPendingLink);
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Error checking pending deep link', 'FCMHandler', e, stackTrace);
    }
  }
  
  Future<void> _savePendingDeepLink(String deepLink) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pending_deep_link', deepLink);
      AppLogger.i('📬 [FCM] Saved pending deep link', 'FCMHandler');
    } catch (e) {
      AppLogger.e('❌ [FCM] Failed to save pending deep link', 'FCMHandler', e);
    }
  }
  
  Future<void> _processDeepLink(String deepLink) async {
    try {
      AppLogger.i('📬 [FCM] Processing deep link: $deepLink', 'FCMHandler');
      
      final uri = Uri.tryParse(deepLink);
      if (uri == null || uri.scheme != 'knot') {
        AppLogger.w('⚠️ [FCM] Invalid deep link', 'FCMHandler');
        return;
      }
      
      if (uri.host == 'chat' && uri.pathSegments.isNotEmpty) {
        final chatId = uri.pathSegments.first;
        await _handleChatDeepLink(chatId);
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Error processing deep link', 'FCMHandler', e, stackTrace);
    }
  }
  
  Future<void> _handleChatDeepLink(String chatId) async {
    try {
      if (_ref == null) return;
      
      final authState = _ref!.read(authProvider);
      if (!authState.isAuthenticated) {
        await _savePendingDeepLink('knot://chat/$chatId');
        return;
      }
      
      await _fetchUndeliveredMessages();
      await _navigateToChat(chatId);
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Error handling chat deep link', 'FCMHandler', e, stackTrace);
    }
  }
  
  Future<void> _fetchUndeliveredMessages() async {
    try {
      final apiService = serviceLocator.apiService;
      final response = await apiService.dio.get('/messages/undelivered');
      
      if (response.statusCode != 200) return;
      
      final data = response.data;
      final messages = data['messages'] as List<dynamic>? ?? [];
      
      AppLogger.i('📥 [FCM] Found ${messages.length} undelivered messages', 'FCMHandler');
      
      if (messages.isNotEmpty) {
        await _fetchMessagesContent(messages);
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Error fetching messages', 'FCMHandler', e, stackTrace);
    }
  }
  
  Future<void> _fetchMessagesContent(List<dynamic> messages) async {
    try {
      final Map<String, List<String>> messageGroups = {};
      
      for (final message in messages) {
        final messageId = message['message_id'] as String?;
        final chatId = message['chat_id'] as int?;
        final dmUniqueId = message['dm_unique_id'] as String?;
        
        if (messageId == null) continue;
        
        final groupKey = chatId != null ? 'chat_$chatId' : 'dm_$dmUniqueId';
        messageGroups.putIfAbsent(groupKey, () => []);
        messageGroups[groupKey]!.add(messageId);
      }
      
      for (final entry in messageGroups.entries) {
        await _fetchGroupContent(entry.key, entry.value);
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Error fetching content', 'FCMHandler', e, stackTrace);
    }
  }
  
  Future<void> _fetchGroupContent(String groupKey, List<String> messageIds) async {
    try {
      final apiService = serviceLocator.apiService;
      Map<String, dynamic> requestBody = {'message_ids': messageIds};
      
      if (groupKey.startsWith('chat_')) {
        final chatId = int.tryParse(groupKey.substring(5));
        if (chatId != null) requestBody['chat_id'] = chatId;
      } else if (groupKey.startsWith('dm_')) {
        final dmUniqueId = groupKey.substring(3);
        if (dmUniqueId != 'null') requestBody['dm_unique_id'] = dmUniqueId;
      }
      
      final response = await apiService.dio.post('/messages/content', data: requestBody);
      if (response.statusCode != 200) return;
      
      final data = response.data;
      final contentMessages = data['messages'] as List<dynamic>? ?? [];
      
      for (final contentMessage in contentMessages) {
        await _processMessageContent(contentMessage);
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Error fetching group content', 'FCMHandler', e, stackTrace);
    }
  }
  
  Future<void> _processMessageContent(Map<String, dynamic> contentMessage) async {
    try {
      final messageId = contentMessage['message_id'] as String?;
      final encryptedContent = contentMessage['encrypted_content'] as String?;
      
      if (messageId == null || encryptedContent == null) return;
      
      String? decryptedContent;
      try {
        decryptedContent = encryptedContent; // Заглушка
      } catch (e) {
        decryptedContent = '[Ошибка расшифровки]';
      }
      
      final storageService = serviceLocator.storageService;
      await storageService.saveDecryptedMessage(messageId, decryptedContent);
      
      AppLogger.i('✅ [FCM] Message $messageId processed', 'FCMHandler');
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Error processing message', 'FCMHandler', e, stackTrace);
    }
  }
  
  Future<void> _navigateToChat(String chatId) async {
    try {
      final navigationService = serviceLocator.navigationService;
      navigationService.navigateToChat(chatId: chatId);
      AppLogger.i('✅ [FCM] Navigation completed', 'FCMHandler');
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Navigation error', 'FCMHandler', e, stackTrace);
    }
  }
  
  Future<void> markMessagesAsRead(List<String> messageIds) async {
    try {
      if (messageIds.isEmpty) return;
      
      final apiService = serviceLocator.apiService;
      final response = await apiService.dio.post('/messages/mark-read', data: {'message_ids': messageIds});
      
      if (response.statusCode == 200) {
        AppLogger.i('✅ [FCM] Marked ${messageIds.length} messages as read', 'FCMHandler');
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Error marking messages as read', 'FCMHandler', e, stackTrace);
    }
  }
}

final fcmHandler = FCMHandler();

/// ✅ НОВОЕ: Обработка действий из уведомлений
Future<void> handleNotificationAction(String actionId, String chatId, String? messageId) async {
  try {
    AppLogger.i('🔔 [FCM] Handling notification action: $actionId', 'FCMHandler');
    
    switch (actionId) {
      case 'mark_read':
        if (messageId != null) {
          await fcmHandler.markMessagesAsRead([messageId]);
        }
        break;
      case 'reply':
        // Открываем чат для ответа
        await fcmHandler._navigateToChat(chatId);
        break;
      default:
        AppLogger.w('⚠️ [FCM] Unknown notification action: $actionId', 'FCMHandler');
    }
  } catch (e, stackTrace) {
    AppLogger.e('❌ [FCM] Error handling notification action', 'FCMHandler', e, stackTrace);
  }
}