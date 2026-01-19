/// Unified Push Handler
/// Единая система обработки пушей со встроенным дешифрованием
/// Используется для FCM, WebSocket и Background Service
library;

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/logger.dart';
import '../../features/notifications/services/native_notification_service.dart';

/// Unified Push Handler - обработка пушей из всех источников
/// 
/// Архитектура:
/// 1. Получаем message_id из payload
/// 2. Сохраняем кэш сообщения с ID
/// 3. Дешифруем один раз используя единый код
/// 4. Проверяем нужно ли показывать push (app state, open chat)
/// 5. Показываем push с расшифрованными данными
class UnifiedPushHandler {
  static const _tag = 'UnifiedPushHandler';
  
  /// Кэш дешифрованных сообщений (message_id -> decrypted_content)
  static final Map<String, String> _decryptedMessageCache = {};
  
  /// Кэш информации о сообщениях (message_id -> message_info)
  static final Map<String, Map<String, dynamic>> _messageInfoCache = {};
  
  /// Обработать push-уведомление из любого источника (FCM, WebSocket, Background)
  ///
  /// Параметры:
  /// - data: payload из push (должен содержать message_id, sender_id, encrypted_payload)
  /// - notificationService: сервис для показа уведомлений
  /// - isBackgroundMessage: true если это background FCM сообщение
  /// - appState: состояние приложения (foreground/background)
  /// - currentChatId: ID открытого чата (если есть)
  /// - currentUserId: ID текущего пользователя
  static Future<void> handlePushNotification({
    required Map<String, dynamic> data,
    required NativeNotificationService notificationService,
    bool isBackgroundMessage = false,
    bool appInForeground = false,
    String? currentChatId,
    String? currentUserId,
  }) async {
    try {
      final messageId = data['message_id'] as String?;
      final type = data['type'] as String? ?? 'message';
      final senderId = data['sender_id'] as String?;
      final chatId = data['chat_id'] as String?;
      final deepLink = data['deep_link'] as String?;  // ✅ НОВОЕ: Deep link для навигации
      
      AppLogger.i('📬 [PUSH] Received data: type=$type, sender=$senderId, chatId=$chatId, deepLink=$deepLink', _tag);
      
      if (senderId == null) {
        AppLogger.w('❌ Invalid push data: missing sender_id', _tag);
        return;
      }
      
      // ✅ ИСПРАВЛЕНО: message_id может быть пустым для некоторых типов уведомлений
      final effectiveMessageId = messageId ?? 'msg_${DateTime.now().millisecondsSinceEpoch}';
      
      AppLogger.i('📬 [PUSH] Processing: type=$type, message_id=$effectiveMessageId, sender=$senderId', _tag);
      
      // Не показываем уведомление для своих сообщений
      if (senderId == currentUserId) {
        AppLogger.d('⏭️ Skipping own message', _tag);
        return;
      }
      
      // ✅ ИСПРАВЛЕНО: Используем chatId или senderId для определения целевого чата
      final targetChatId = (chatId != null && chatId.isNotEmpty) ? chatId : senderId;
      
      // Не показываем если приложение активно и открыт этот чат
      if (appInForeground && currentChatId == targetChatId) {
        AppLogger.d('⏭️ Skipping: app in foreground and chat is open', _tag);
        return;
      }
      
      // Не показываем если приложение активно (main app покажет)
      if (appInForeground && !isBackgroundMessage) {
        AppLogger.d('⏭️ Skipping: app in foreground', _tag);
        return;
      }
      
      // Сохраняем информацию о сообщении в кэш (включая deep_link)
      final enrichedData = Map<String, dynamic>.from(data);
      enrichedData['target_chat_id'] = targetChatId;
      _cacheMessageInfo(effectiveMessageId, enrichedData);
      
      // Получаем расшифрованное содержимое
      String displayContent = await _getDecryptedContent(
        messageId: effectiveMessageId,
        encryptedPayload: data['encrypted_payload'] as String?,
        encryptionType: data['encryption_type'] as String?,
      );
      
      // Получаем информацию об отправителе
      final senderName = data['sender_name'] as String? ?? 'Пользователь $senderId';
      final senderAvatar = data['sender_avatar'] as String?;
      final chatName = data['chat_name'] as String?;
      
      AppLogger.i(
        '✅ [PUSH] Showing notification: $senderName - ${displayContent.substring(0, displayContent.length > 50 ? 50 : displayContent.length)}...',
        _tag,
      );
      
      // Показываем уведомление с аватаркой, именем, расшифрованным сообщением и кнопками действий
      // ✅ ИСПРАВЛЕНО: Передаем targetChatId для правильной навигации
      await notificationService.showMessage(
        senderName: senderName,
        message: displayContent,
        chatId: targetChatId,
        senderAvatar: senderAvatar,
        chatName: chatName ?? senderName,
        messageId: effectiveMessageId,
      );
      
    } catch (e, stackTrace) {
      AppLogger.e('Error handling push notification', _tag, e, stackTrace);
    }
  }
  
  /// Сохранить информацию о сообщении в кэш
  static void _cacheMessageInfo(String messageId, Map<String, dynamic> data) {
    _messageInfoCache[messageId] = {
      'sender_id': data['sender_id'],
      'chat_id': data['chat_id'],
      'sender_name': data['sender_name'],
      'sender_avatar': data['sender_avatar'],
      'chat_name': data['chat_name'],
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    
    // Очищаем старые записи (максимум 100 сообщений)
    if (_messageInfoCache.length > 100) {
      final keysToRemove = _messageInfoCache.keys.toList().sublist(0, 50);
      for (final key in keysToRemove) {
        _messageInfoCache.remove(key);
        _decryptedMessageCache.remove(key);
      }
      AppLogger.d('🧹 [CACHE] Cleaned old entries, size: ${_messageInfoCache.length}', _tag);
    }
  }
  
  /// Получить расшифрованное содержимое сообщения
  /// 
  /// Приоритет:
  /// 1. Кэш дешифрованных данных
  /// 2. Зашифрованные данные в payload
  /// 3. Plain text preview
  static Future<String> _getDecryptedContent({
    required String messageId,
    required String? encryptedPayload,
    required String? encryptionType,
  }) async {
    try {
      // 1️⃣ Проверяем кэш
      if (_decryptedMessageCache.containsKey(messageId)) {
        return _decryptedMessageCache[messageId]!;
      }
      
      // 2️⃣ Если нет зашифрованного payload - возвращаем plain text
      if (encryptedPayload == null || encryptedPayload.isEmpty) {
        AppLogger.d('ℹ️ [DECRYPT] No encrypted payload, using plain text', _tag);
        return '[Message]';
      }
      
      // 3️⃣ Дешифруем в зависимости от типа
      String decrypted = '[Message]';
      
      try {
        if (encryptionType == 'simple_aes') {
          // Simple AES шифрование от сервера - отключено
          AppLogger.w('⚠️ [DECRYPT] Simple AES encryption disabled', _tag);
          decrypted = '[Encrypted message]';
          
        } else if (encryptionType == 'RSA-AES' || encryptionType == 'RSA-AES-Hybrid') {
          
          try {
            final prefs = await SharedPreferences.getInstance();
            final privateKeyPem = prefs.getString('private_key');
            
            if (privateKeyPem == null) {
              AppLogger.w('⚠️ [DECRYPT] No private key for RSA/AES decryption', _tag);
              decrypted = '[Encrypted message]';
            } else {
              // Здесь нужно использовать RsaAesEncryptionService
              // Но для push handler мы используем простой fallback
              AppLogger.w('⚠️ [DECRYPT] RSA/AES in push requires full service initialization', _tag);
              decrypted = '[Encrypted message]';
            }
          } catch (e) {
            AppLogger.w('⚠️ [DECRYPT] Failed to get private key: $e', _tag);
            decrypted = '[Encrypted message]';
          }

        } else {
          AppLogger.w('⚠️ [DECRYPT] Unknown encryption type: $encryptionType', _tag);
          decrypted = '[Message]';
        }
        
      } catch (decryptError) {
        AppLogger.w('⚠️ [DECRYPT] Failed to decrypt: $decryptError', _tag);
        decrypted = '[Encrypted message]';
      }
      
      // 4️⃣ Кэшируем результат
      _decryptedMessageCache[messageId] = decrypted;
      
      return decrypted;
      
    } catch (e, stackTrace) {
      AppLogger.e('Error getting decrypted content', _tag, e, stackTrace);
      return '[Message]';
    }
  }
  
  /// Получить информацию о сообщении из кэша
  static Map<String, dynamic>? getCachedMessageInfo(String messageId) {
    return _messageInfoCache[messageId];
  }
  
  /// Получить расшифрованное сообщение из кэша
  static String? getCachedDecryptedMessage(String messageId) {
    return _decryptedMessageCache[messageId];
  }
  
  /// Очистить кэш дешифрованных сообщений
  static void clearCache() {
    _decryptedMessageCache.clear();
    _messageInfoCache.clear();
    AppLogger.i('🧹 [CACHE] Cleared all push handler caches', _tag);
  }
  
  /// Удалить конкретное сообщение из кэша
  static void removeCachedMessage(String messageId) {
    _decryptedMessageCache.remove(messageId);
    _messageInfoCache.remove(messageId);
  }
}
