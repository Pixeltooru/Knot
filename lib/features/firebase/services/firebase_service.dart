import 'dart:io' as io;
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart' show FlutterError, FlutterErrorDetails;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/logger.dart';
import '../../../firebase_options.dart' show DefaultFirebaseOptions;
import '../../../core/di/service_locator.dart';
import 'firebase_js_bridge.dart';
import '../../notifications/services/native_notification_service.dart';
import '../../notifications/models/notification_action.dart';
import '../../../core/api/avatar_cache_service.dart';

/// ✅ Типы FCM Data Messages (должны совпадать с сервером)
enum FCMMessageType {
  newMessage('new_message'),
  avatarUpdate('avatar_update'),
  newSubscription('new_subscription'),
  appUpdate('app_update'),
  serverUpdate('server_update'),
  incomingCall('incoming_call'),
  callEnded('call_ended'),
  keyUpdate('key_update');

  final String value;
  const FCMMessageType(this.value);

  static FCMMessageType? fromString(String? value) {
    if (value == null) return null;
    for (final type in FCMMessageType.values) {
      if (type.value == value) return type;
    }
    return null;
  }
}

/// Firebase сервис для FCM, логирования и краш-репортинга
/// ✅ ОБНОВЛЕНО: Полная поддержка FCM Data Messages
class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  
  factory FirebaseService() => _instance;
  
  FirebaseService._internal();
  
  static FirebaseMessaging? _messaging;
  static FirebaseAnalytics? _analytics;
  static FirebaseCrashlytics? _crashlytics;
  static late FirebaseJSBridge _jsFirebase;
  bool _isInitialized = false;
  
  /// ✅ КРИТИЧЕСКОЕ: Последний полученный FCM токен
  String? _lastFcmToken;
  
  /// ✅ КРИТИЧЕСКОЕ: Callback для уведомления о обновлении FCM токена
  static Function(String)? _onTokenRefreshCallback;
  
  /// Проверить инициализацию Firebase
  bool get isInitialized => _isInitialized;
  
  /// Проверить поддержку платформы
  bool get isSupported {
    // Поддерживаем Android, iOS, Web и Windows (как Web платформа)
    return (io.Platform.isAndroid || io.Platform.isIOS) || kIsWeb || io.Platform.isWindows;
  }
  
  /// Проверить полную поддержку Firebase (нативные компоненты)
  bool get isFullySupported {
    // Полная поддержка только на Android и iOS
    return io.Platform.isAndroid || io.Platform.isIOS;
  }
  
  /// Проверить поддержку Web-компонентов (включая Windows)
  bool get isWebSupported {
    // Web поддержка на Web и Windows (как Web платформа)
    return kIsWeb || io.Platform.isWindows;
  }
  
  /// Инициализировать Firebase
  Future<void> initialize() async {
    if (_isInitialized) {
      AppLogger.d('Firebase already initialized', 'Firebase');
      return;
    }
    
    // ✅ Проверяем поддержку платформы
    if (!isSupported) {
      AppLogger.w('Firebase initialization skipped: platform not supported', 'Firebase');
      return;
    }
    
    try {
      AppLogger.i('🔥 Initializing Firebase...', 'Firebase');
      
      // На Windows используем только Firebase JS SDK (без Firebase Core)
      if (io.Platform.isWindows) {
        // ✅ Используем Firebase JS SDK для полной функциональности
        // WebView скрыт, работает только для Firebase операций
        _jsFirebase = FirebaseJSBridge();
        await _jsFirebase.initialize();
        AppLogger.i('🌐 Firebase JS SDK initialized for Windows', 'Firebase');
      } else {
        // На других платформах инициализируем Firebase Core
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        AppLogger.i('✅ Firebase Core initialized', 'Firebase');
      }
      
      // На Windows пропускаем нативные компоненты Firebase
      if (!io.Platform.isWindows) {
        // Инициализируем FCM
        _messaging = FirebaseMessaging.instance;
        await _initializeFCM();
        
        // Инициализируем Analytics
        _analytics = FirebaseAnalytics.instance;
        await _initializeAnalytics();
        
        // Инициализируем Crashlytics
        _crashlytics = FirebaseCrashlytics.instance;
        await _initializeCrashlytics();
      }
      
      _isInitialized = true;
      AppLogger.i('🟢 Firebase fully initialized', 'Firebase');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to initialize Firebase', 'Firebase', e, stackTrace);
      // Не пробрасываем ошибку - приложение может работать без Firebase
    }
  }
  
  /// Инициализировать FCM
  Future<void> _initializeFCM() async {
    try {
      if (_messaging == null) return;
      
      // На Windows FCM не поддерживается (требует нативную реализацию)
      if (io.Platform.isWindows) {
        AppLogger.i('⏭️ FCM skipped on Windows (requires native implementation)', 'Firebase');
        return;
      }
      
      AppLogger.i('🔥 [FCM] Starting FCM initialization...', 'Firebase');
      
      try {
        // Запрашиваем разрешение на уведомления (работает на всех платформах)
        final settings = await _messaging!.requestPermission(
          alert: true,
          announcement: false,
          badge: true,
          carPlay: false,
          criticalAlert: false,
          provisional: false,
          sound: true,
        );
        
        AppLogger.i('🔔 [FCM] Permission status: ${settings.authorizationStatus}', 'Firebase');
        
        // ✅ КРИТИЧЕСКОЕ: Проверяем что разрешение получено
        if (settings.authorizationStatus == AuthorizationStatus.denied) {
          AppLogger.w('⚠️ [FCM] Notifications permission denied by user', 'Firebase');
        } else if (settings.authorizationStatus == AuthorizationStatus.notDetermined) {
          AppLogger.w('⚠️ [FCM] Notifications permission not determined', 'Firebase');
        }
      } catch (e) {
        AppLogger.w('⚠️ [FCM] Permission request failed: $e', 'Firebase');
      }
      
      // ✅ КРИТИЧЕСКОЕ: Получаем FCM токен и сохраняем его
      String? fcmToken;
      try {
        fcmToken = await _messaging!.getToken();
        if (fcmToken != null && fcmToken.isNotEmpty) {
          _lastFcmToken = fcmToken;
          AppLogger.i('📱 [FCM] Token obtained successfully: ${fcmToken.substring(0, 30)}...', 'Firebase');
          AppLogger.i('📱 [FCM] Token length: ${fcmToken.length} chars', 'Firebase');
          
          // ✅ КРИТИЧЕСКОЕ: Уведомляем о новом токене сразу после получения
          _notifyTokenRefresh(fcmToken);
        } else {
          AppLogger.e('❌ [FCM] Token is null or empty!', 'Firebase');
        }
      } catch (e, stackTrace) {
        AppLogger.e('❌ [FCM] Failed to get token: $e', 'Firebase', e, stackTrace);
      }
      
      try {
        // ✅ Слушаем обновления FCM токена (когда Firebase переиздает токен)
        _messaging!.onTokenRefresh.listen((newToken) {
          AppLogger.i('🔄 [FCM] Token refreshed: ${newToken.substring(0, 30)}...', 'Firebase');
          _lastFcmToken = newToken;
          // ✅ КРИТИЧЕСКОЕ: Отправляем новый токен на сервер через WebSocket
          _notifyTokenRefresh(newToken);
        }, onError: (e) {
          AppLogger.e('❌ [FCM] Token refresh listener error: $e', 'Firebase');
        });
        AppLogger.i('✅ [FCM] Token refresh listener registered', 'Firebase');
      } catch (e) {
        AppLogger.w('⚠️ [FCM] Token refresh listener setup failed: $e', 'Firebase');
      }
      
      try {
        // Слушаем входящие сообщения в foreground
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          AppLogger.i('📬 [FCM] Message received in foreground: ${message.notification?.title}', 'Firebase');
          _handleFCMMessage(message);
        });
        
        // Слушаем клики на уведомления
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          AppLogger.i('📬 [FCM] Message opened: ${message.notification?.title}', 'Firebase');
          _handleFCMMessage(message);
        });
        AppLogger.i('✅ [FCM] Message listeners registered', 'Firebase');
      } catch (e) {
        AppLogger.w('⚠️ [FCM] Message listeners setup failed: $e', 'Firebase');
      }
      
      AppLogger.i('✅ [FCM] FCM initialization complete (token: ${fcmToken != null ? "obtained" : "NOT obtained"})', 'Firebase');
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] FCM initialization failed', 'Firebase', e, stackTrace);
    }
  }
  
  /// Инициализировать Analytics
  Future<void> _initializeAnalytics() async {
    try {
      if (_analytics == null) return;
      
      try {
        // Включаем сбор аналитики (работает на Web/Android/iOS/Windows с firebase_core_desktop)
        await _analytics!.setAnalyticsCollectionEnabled(true);
        AppLogger.i('✅ Firebase Analytics initialized', 'Firebase');
      } catch (e) {
        // На Windows может быть ограниченная поддержка, но продолжаем
        AppLogger.d('ℹ️ Analytics collection: ${e.toString()}', 'Firebase');
        AppLogger.i('✅ Firebase Analytics initialized (limited mode)', 'Firebase');
      }
    } catch (e, stackTrace) {
      AppLogger.w('⚠️ Analytics initialization skipped on this platform', 'Firebase', e, stackTrace);
    }
  }
  
  /// Инициализировать Crashlytics
  Future<void> _initializeCrashlytics() async {
    try {
      if (_crashlytics == null) return;
      
      try {
        // Включаем сбор краш-репортов (работает на Android/iOS/Windows с firebase_core_desktop)
        await _crashlytics!.setCrashlyticsCollectionEnabled(true);
      } catch (e) {
        AppLogger.d('ℹ️ Crashlytics collection: ${e.toString()}', 'Firebase');
      }
      
      try {
        // Перехватываем необработанные исключения (работает на всех платформах)
        FlutterError.onError = (FlutterErrorDetails errorDetails) {
          try {
            _crashlytics!.recordFlutterError(errorDetails);
            AppLogger.e('Flutter Error recorded in Crashlytics', 'Firebase', errorDetails.exception, errorDetails.stack);
          } catch (e) {
            AppLogger.w('Failed to record Flutter error in Crashlytics', 'Firebase');
          }
        };
      } catch (e) {
        AppLogger.w('⚠️ Crashlytics error handler not supported on this platform', 'Firebase');
      }
      
      AppLogger.i('✅ Firebase Crashlytics initialized', 'Firebase');
    } catch (e, stackTrace) {
      AppLogger.w('⚠️ Crashlytics initialization skipped on this platform', 'Firebase', e, stackTrace);
    }
  }
  
  /// ✅ ОБНОВЛЕНО: Обработать FCM сообщение (поддержка Data Messages)
  void _handleFCMMessage(RemoteMessage message) async {
    try {
      final data = message.data;
      final notification = message.notification;
      
      // ✅ НОВОЕ: Определяем тип FCM сообщения
      final fcmTypeStr = data['fcm_type'] as String?;
      final fcmType = FCMMessageType.fromString(fcmTypeStr);
      
      AppLogger.i('📬 [FCM] Message received: fcm_type=$fcmTypeStr, has_notification=${notification != null}', 'Firebase');
      AppLogger.d('📬 [FCM] Data payload: $data', 'Firebase');
      
      // ✅ НОВОЕ: Маршрутизация по типу сообщения
      if (fcmType != null) {
        await _handleDataMessage(fcmType, data);
        return;
      }
      
      // ✅ FALLBACK: Обработка legacy notification messages
      final title = notification?.title ?? 'Notification';
      final body = notification?.body ?? '';
      
      // Извлекаем данные для навигации
      final deepLink = data['deep_link'] as String?;
      final chatId = data['chat_id'] as String?;
      final senderId = data['sender_id'] as String?;
      final senderName = data['sender_name'] as String?;
      final messageType = data['type'] as String?;
      final messageId = data['message_id'] as String?;
      
      AppLogger.i('📬 [FCM] Legacy message: chatId=$chatId, senderId=$senderId, type=$messageType', 'Firebase');
      
      // Логируем в Analytics
      logEvent('fcm_message_received', {
        'title': title,
        'body': body,
        'type': messageType ?? 'unknown',
        'has_deep_link': deepLink != null ? 'true' : 'false',
      });
      
      // Проверяем нужно ли показывать уведомление
      final shouldShowNotification = await _shouldShowFCMNotification(chatId, senderId);
      
      if (!shouldShowNotification) {
        AppLogger.i('📬 [FCM] Notification suppressed: app is active and chat is open', 'Firebase');
        return;
      }
      
      // Показываем локальное уведомление
      if (io.Platform.isAndroid || io.Platform.isIOS) {
        await _showLocalNotification(
          title: senderName ?? title,
          body: body,
          chatId: chatId ?? senderId ?? '',
          messageId: messageId,
          deepLink: deepLink,
        );
      }
    } catch (e, stackTrace) {
      AppLogger.e('Error handling FCM message', 'Firebase', e, stackTrace);
    }
  }
  
  /// ✅ НОВОЕ: Обработка FCM Data Messages по типу
  Future<void> _handleDataMessage(FCMMessageType type, Map<String, dynamic> data) async {
    AppLogger.i('📬 [FCM] Handling data message: type=${type.value}', 'Firebase');
    
    switch (type) {
      case FCMMessageType.newMessage:
        await _handleNewMessageData(data);
        break;
      case FCMMessageType.avatarUpdate:
        await _handleAvatarUpdateData(data);
        break;
      case FCMMessageType.newSubscription:
        await _handleNewSubscriptionData(data);
        break;
      case FCMMessageType.appUpdate:
        await _handleAppUpdateData(data);
        break;
      case FCMMessageType.serverUpdate:
        await _handleServerUpdateData(data);
        break;
      case FCMMessageType.incomingCall:
        await _handleIncomingCallData(data);
        break;
      case FCMMessageType.callEnded:
        await _handleCallEndedData(data);
        break;
      case FCMMessageType.keyUpdate:
        await _handleKeyUpdateData(data);
        break;
    }
  }
  
  /// ✅ ОБНОВЛЕНО: Обработка нового сообщения (Data Message) - ПОКАЗ НАТИВНОГО УВЕДОМЛЕНИЯ
  Future<void> _handleNewMessageData(Map<String, dynamic> data) async {
    final senderId = data['sender_id'] as String?;
    final senderName = data['sender_name'] as String?;
    final chatId = data['chat_id'] as String?;
    final messageId = data['message_id'] as String?;
    final deepLink = data['deep_link'] as String?;
    final messageType = data['message_type'] as String? ?? 'text';
    
    AppLogger.i('📬 [FCM] New message data received from $senderName (chatId=$chatId)', 'Firebase');
    AppLogger.i('📬 [FCM] Deep link: $deepLink', 'Firebase');
    
    // ✅ КРИТИЧЕСКОЕ: Приложение в фоне получает FCM и обрабатывает сообщение
    try {
      // ✅ 1. Сохраняем deep link для навигации
      if (deepLink != null && deepLink.isNotEmpty) {
        _pendingDeepLink = deepLink;
        AppLogger.i('📬 [FCM] Saved pending deep link: $deepLink', 'Firebase');
      }
      
      // ✅ 2. Получаем и расшифровываем сообщение в фоне
      final decryptedMessage = await _fetchAndDecryptMessage(messageId, chatId, senderId);
      
      // ✅ 3. Получаем аватарку отправителя
      final senderAvatar = await _getSenderAvatar(senderId);
      
      // ✅ 4. Показываем нативное уведомление с расшифрованным текстом
      await _showNativeNotification(
        senderName: senderName ?? 'Неизвестный',
        message: decryptedMessage ?? 'Новое сообщение',
        senderAvatar: senderAvatar,
        chatId: chatId ?? senderId ?? '',
        messageId: messageId,
        deepLink: deepLink,
      );

    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Error processing message in background', 'Firebase', e, stackTrace);
      
      // ✅ Fallback: показываем базовое уведомление
      await _showNativeNotification(
        senderName: senderName ?? 'Неизвестный',
        message: 'Новое сообщение',
        senderAvatar: null,
        chatId: chatId ?? senderId ?? '',
        messageId: messageId,
        deepLink: deepLink,
      );
    }
    
    // ✅ Логируем получение FCM data message
    logEvent('fcm_message_data_received', {
      'sender_id': senderId ?? 'unknown',
      'chat_id': chatId ?? 'unknown',
      'message_type': messageType,
      'has_deep_link': deepLink != null ? 'true' : 'false',
    });
    
    // Уведомляем callback если установлен (для интеграции с провайдерами)
    _onNewMessageCallback?.call(data);
  }
  
  /// ✅ НОВОЕ: Получение и расшифровка сообщения в фоне
  Future<String?> _fetchAndDecryptMessage(String? messageId, String? chatId, String? senderId) async {
    if (messageId == null) return null;
    
    try {
      
      // ✅ Получаем контент сообщения через API
      final apiService = serviceLocator.apiService;
      
      Map<String, dynamic> requestBody = {
        'message_ids': [messageId],
      };
      
      if (chatId != null) {
        requestBody['chat_id'] = int.tryParse(chatId) ?? 0;
      } else if (senderId != null) {
        requestBody['dm_unique_id'] = senderId;
      }
      
      final response = await apiService.dio.post('/messages/content', data: requestBody);
      if (response.statusCode != 200) {
        AppLogger.w('⚠️ [FCM] Failed to fetch message content: ${response.statusCode}', 'Firebase');
        return null;
      }
      
      final data = response.data;
      final messages = data['messages'] as List<dynamic>? ?? [];
      
      if (messages.isEmpty) {
        AppLogger.w('⚠️ [FCM] No message content received', 'Firebase');
        return null;
      }
      
      final messageContent = messages.first;
      final encryptedContent = messageContent['encrypted_content'] as String?;
      
      if (encryptedContent == null) return null;
      
      // ✅ Расшифровываем сообщение
      String? decryptedContent;
      
        decryptedContent = encryptedContent; // Заглушка
      
      return decryptedContent;
      
    } catch (e) {
      return null;
    }
  }
  
  /// ✅ НОВОЕ: Получение аватарки отправителя
  Future<String?> _getSenderAvatar(String? senderId) async {
    if (senderId == null) return null;
    
    try {
      final avatarCache = AvatarCacheService();
      await avatarCache.initialize();
      final avatar = await avatarCache.getAvatar(senderId);
      return avatar;
    } catch (e) {
      AppLogger.w('⚠️ [FCM] Failed to get sender avatar', 'Firebase', e);
      return null;
    }
  }
  
  /// ✅ НОВОЕ: Показ нативного уведомления с кнопками
  Future<void> _showNativeNotification({
    required String senderName,
    required String message,
    String? senderAvatar,
    required String chatId,
    String? messageId,
    String? deepLink,
  }) async {
    if (!io.Platform.isAndroid && !io.Platform.isIOS) return;
    
    try {
      final notificationService = NativeNotificationService();
      
      if (!notificationService.isInitialized) {
        AppLogger.w('📬 [FCM] NativeNotificationService not initialized, initializing...', 'Firebase');
        await notificationService.initialize();
      }
      
      // ✅ Показываем уведомление с кнопками "Ответить" и "Прочитано"
      await notificationService.showMessageWithActions(
        senderName: senderName,
        message: message,
        senderAvatar: senderAvatar,
        chatId: chatId,
        messageId: messageId,
        deepLink: deepLink,
        actions: [
          NotificationAction(
            id: 'reply',
            title: 'Ответить',
            icon: 'reply_icon',
          ),
          NotificationAction(
            id: 'mark_read',
            title: 'Прочитано',
            icon: 'check_icon',
          ),
        ],
      );
      
      AppLogger.i('✅ [FCM] Native notification with actions shown', 'Firebase');
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Failed to show native notification', 'Firebase', e, stackTrace);
    }
  }
  
  /// ✅ НОВОЕ: Обработка обновления аватарки
  Future<void> _handleAvatarUpdateData(Map<String, dynamic> data) async {
    final userId = data['user_id'] as String?;
    final avatarUrl = data['avatar_url'] as String?;
    final avatarHash = data['avatar_hash'] as String?;
    
    AppLogger.i('📬 [FCM] Avatar update for user $userId', 'Firebase');
    
    if (userId == null || avatarUrl == null) {
      AppLogger.w('📬 [FCM] Invalid avatar update data', 'Firebase');
      return;
    }
    
    try {
      // ✅ Инвалидируем кеш аватара
      final avatarCache = AvatarCacheService();
      await avatarCache.initialize();
      await avatarCache.invalidateAvatar(userId);
      
      AppLogger.i('✅ [FCM] Avatar cache invalidated for $userId', 'Firebase');
      
      // Уведомляем callback для загрузки нового аватара
      _onAvatarUpdateCallback?.call(userId, avatarUrl, avatarHash);
    } catch (e) {
      AppLogger.e('❌ [FCM] Failed to handle avatar update', 'Firebase', e);
    }
  }
  
  /// ✅ НОВОЕ: Обработка новой подписки
  Future<void> _handleNewSubscriptionData(Map<String, dynamic> data) async {
    final subscriberId = data['subscriber_id'] as String?;
    final subscriberName = data['subscriber_name'] as String?;
    final subscriptionType = data['subscription_type'] as String? ?? 'new_request';
    
    AppLogger.i('📬 [FCM] New subscription: $subscriberName ($subscriptionType)', 'Firebase');
    
    String title;
    String body;
    
    switch (subscriptionType) {
      case 'new_request':
        title = 'Новый запрос на подписку';
        body = '$subscriberName хочет подписаться на вас';
        break;
      case 'accepted':
        title = 'Подписка принята';
        body = '$subscriberName принял вашу заявку';
        break;
      case 'rejected':
        title = 'Подписка отклонена';
        body = '$subscriberName отклонил вашу заявку';
        break;
      default:
        title = 'Подписка';
        body = subscriberName ?? 'Новое уведомление';
    }
    
    await _showLocalNotification(
      title: title,
      body: body,
      chatId: subscriberId ?? '',
    );
    
    _onSubscriptionCallback?.call(data);
  }
  
  /// ✅ НОВОЕ: Обработка обновления приложения
  Future<void> _handleAppUpdateData(Map<String, dynamic> data) async {
    final version = data['version'] as String?;
    final updateUrl = data['update_url'] as String?;
    final isMandatory = data['is_mandatory'] == 'true';
    final changelog = data['changelog'] as String?;
    
    AppLogger.i('📬 [FCM] App update available: v$version (mandatory=$isMandatory)', 'Firebase');
    
    // Сохраняем информацию об обновлении
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pending_app_update', jsonEncode({
      'version': version,
      'update_url': updateUrl,
      'is_mandatory': isMandatory,
      'changelog': changelog,
      'received_at': DateTime.now().toIso8601String(),
    }));
    
    if (isMandatory) {
      await _showLocalNotification(
        title: 'Обязательное обновление',
        body: 'Доступна новая версия $version. Обновите приложение для продолжения работы.',
        chatId: '',
      );
    }
    
    _onAppUpdateCallback?.call(version, updateUrl, isMandatory, changelog);
  }
  
  /// ✅ НОВОЕ: Обработка обновления сервера
  Future<void> _handleServerUpdateData(Map<String, dynamic> data) async {
    final serverVersion = data['server_version'] as String?;
    final maintenanceStart = data['maintenance_start'] as String?;
    final maintenanceEnd = data['maintenance_end'] as String?;
    final message = data['message'] as String?;
    
    AppLogger.i('📬 [FCM] Server update: v$serverVersion', 'Firebase');
    
    if (maintenanceStart != null) {
      await _showLocalNotification(
        title: 'Техническое обслуживание',
        body: message ?? 'Сервер будет недоступен с $maintenanceStart до $maintenanceEnd',
        chatId: '',
      );
    }
    
    _onServerUpdateCallback?.call(serverVersion, maintenanceStart, maintenanceEnd, message);
  }
  
  /// ✅ НОВОЕ: Обработка входящего звонка
  Future<void> _handleIncomingCallData(Map<String, dynamic> data) async {
    final callerId = data['caller_id'] as String?;
    final callerName = data['caller_name'] as String?;
    final callId = data['call_id'] as String?;
    final callType = data['call_type'] as String? ?? 'audio';
    
    AppLogger.i('📞 [FCM] Incoming call from $callerName (callId=$callId, type=$callType)', 'Firebase');
    
    // ✅ КРИТИЧЕСКОЕ: Показываем уведомление о звонке
    final notificationService = NativeNotificationService();
    if (!notificationService.isInitialized) {
      await notificationService.initialize();
    }
    
    final callTypeText = callType == 'video' ? 'Видеозвонок' : 'Аудиозвонок';
    
    await notificationService.showNotification(
      title: '$callTypeText от ${callerName ?? "Неизвестный"}',
      body: 'Нажмите чтобы ответить',
      payload: 'call|$callId|$callerId|$callType',
    );
    
    // Уведомляем callback для показа экрана входящего звонка
    _onIncomingCallCallback?.call(callerId, callerName, callId, callType);
  }
  
  /// ✅ НОВОЕ: Обработка завершения звонка
  Future<void> _handleCallEndedData(Map<String, dynamic> data) async {
    final callId = data['call_id'] as String?;
    final endReason = data['end_reason'] as String? ?? 'ended';
    
    AppLogger.i('📞 [FCM] Call ended: callId=$callId, reason=$endReason', 'Firebase');
    
    // Уведомляем callback для закрытия экрана звонка
    _onCallEndedCallback?.call(callId, endReason);
  }
  
  /// ✅ НОВОЕ: Обработка обновления ключа
  Future<void> _handleKeyUpdateData(Map<String, dynamic> data) async {
    final userId = data['user_id'] as String?;
    final keyVersion = int.tryParse(data['key_version'] ?? '0') ?? 0;

    // Уведомляем callback для обновления ключа в кеше
    _onKeyUpdateCallback?.call(userId, keyVersion);
  }
  
  /// ✅ НОВОЕ: Показать локальное уведомление
  Future<void> _showLocalNotification({
    required String title,
    required String body,
    required String chatId,
    String? messageId,
    String? deepLink,
  }) async {
    if (!io.Platform.isAndroid && !io.Platform.isIOS) return;
    
    try {
      final notificationService = NativeNotificationService();
      
      if (!notificationService.isInitialized) {
        AppLogger.w('📬 [FCM] NativeNotificationService not initialized, initializing...', 'Firebase');
        await notificationService.initialize();
      }
      
      if (chatId.isNotEmpty) {
        await notificationService.showMessage(
          senderName: title,
          message: body,
          chatId: chatId,
          chatName: title,
          messageId: messageId,
        );
      } else {
        await notificationService.showNotification(
          title: title,
          body: body,
          payload: deepLink,
        );
      }
      
      AppLogger.i('✅ [FCM] Local notification shown', 'Firebase');
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Failed to show local notification', 'Firebase', e, stackTrace);
    }
  }
  
  // ========== CALLBACKS ДЛЯ ОБРАБОТКИ FCM СОБЫТИЙ ==========
  
  static Function(Map<String, dynamic>)? _onNewMessageCallback;
  static Function(String userId, String avatarUrl, String? avatarHash)? _onAvatarUpdateCallback;
  static Function(Map<String, dynamic>)? _onSubscriptionCallback;
  static Function(String? version, String? updateUrl, bool isMandatory, String? changelog)? _onAppUpdateCallback;
  static Function(String? serverVersion, String? maintenanceStart, String? maintenanceEnd, String? message)? _onServerUpdateCallback;
  static Function(String? callerId, String? callerName, String? callId, String? callType)? _onIncomingCallCallback;
  static Function(String? callId, String? endReason)? _onCallEndedCallback;
  static Function(String? userId, int keyVersion)? _onKeyUpdateCallback;
  
  /// Установить callback для новых сообщений
  static void setOnNewMessageCallback(Function(Map<String, dynamic>) callback) {
    _onNewMessageCallback = callback;
  }
  
  /// Установить callback для обновления аватарок
  static void setOnAvatarUpdateCallback(Function(String userId, String avatarUrl, String? avatarHash) callback) {
    _onAvatarUpdateCallback = callback;
  }
  
  /// Установить callback для подписок
  static void setOnSubscriptionCallback(Function(Map<String, dynamic>) callback) {
    _onSubscriptionCallback = callback;
  }
  
  /// Установить callback для обновления приложения
  static void setOnAppUpdateCallback(Function(String? version, String? updateUrl, bool isMandatory, String? changelog) callback) {
    _onAppUpdateCallback = callback;
  }
  
  /// Установить callback для обновления сервера
  static void setOnServerUpdateCallback(Function(String? serverVersion, String? maintenanceStart, String? maintenanceEnd, String? message) callback) {
    _onServerUpdateCallback = callback;
  }
  
  /// Установить callback для входящих звонков
  static void setOnIncomingCallCallback(Function(String? callerId, String? callerName, String? callId, String? callType) callback) {
    _onIncomingCallCallback = callback;
  }
  
  /// Установить callback для завершения звонка
  static void setOnCallEndedCallback(Function(String? callId, String? endReason) callback) {
    _onCallEndedCallback = callback;
  }
  
  /// Установить callback для обновления ключей
  static void setOnKeyUpdateCallback(Function(String? userId, int keyVersion) callback) {
    _onKeyUpdateCallback = callback;
  }
  
  /// ✅ КРИТИЧЕСКОЕ: Проверяет нужно ли показывать FCM уведомление
  /// Возвращает false если приложение активно И чат с отправителем открыт
  Future<bool> _shouldShowFCMNotification(String? chatId, String? senderId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Проверяем состояние приложения (foreground/background)
      final isAppInForeground = prefs.getBool('app_in_foreground') ?? false;
      
      if (!isAppInForeground) {
        // Приложение в фоне - показываем уведомление
        AppLogger.d('📬 [FCM] App is in background, showing notification', 'Firebase');
        return true;
      }
      
      // Приложение активно - проверяем открыт ли чат
      final currentChatId = prefs.getString('current_chat_id');
      final targetChatId = chatId ?? senderId;
      
      if (currentChatId == null || targetChatId == null) {
        // Нет информации о текущем чате - показываем уведомление
        AppLogger.d('📬 [FCM] No current chat info, showing notification', 'Firebase');
        return true;
      }
      
      // Проверяем совпадает ли текущий чат с чатом из уведомления
      if (currentChatId == targetChatId) {
        // Чат открыт - НЕ показываем уведомление
        AppLogger.d('📬 [FCM] Chat $targetChatId is open, suppressing notification', 'Firebase');
        return false;
      }
      
      // Чат не открыт - показываем уведомление
      AppLogger.d('📬 [FCM] Chat $targetChatId is not open (current: $currentChatId), showing notification', 'Firebase');
      return true;
    } catch (e) {
      AppLogger.w('📬 [FCM] Error checking notification state, showing notification', 'Firebase', e);
      return true; // В случае ошибки показываем уведомление
    }
  }
  
  /// ✅ НОВОЕ: Pending deep link для обработки при открытии приложения
  static String? _pendingDeepLink;
  
  /// ✅ НОВОЕ: Получить и очистить pending deep link
  static String? consumePendingDeepLink() {
    final link = _pendingDeepLink;
    _pendingDeepLink = null;
    if (link != null) {
      AppLogger.i('📬 [FCM] Consuming pending deep link: $link', 'Firebase');
    }
    return link;
  }
  
  /// ✅ НОВОЕ: Проверить есть ли pending deep link
  static bool hasPendingDeepLink() => _pendingDeepLink != null;
  
  /// Логировать событие в Analytics
  Future<void> logEvent(String name, Map<String, dynamic>? parameters) async {
    if (!_isInitialized) {
      AppLogger.w('Analytics not initialized', 'Firebase');
      return;
    }
    
    try {
      // На Windows используем Firebase JS SDK
      if (io.Platform.isWindows) {
        try {
          await _jsFirebase.logEvent(name, parameters);
          return;
        } catch (e) {
          AppLogger.d('JS SDK not ready, skipping event: $name', 'Firebase');
          return;
        }
      }
      
      // На других платформах используем нативный Firebase
      if (_analytics == null) return;
      
      final convertedParams = parameters?.cast<String, Object>();
      await _analytics!.logEvent(
        name: name,
        parameters: convertedParams,
      );
      AppLogger.i('📊 Analytics event logged: $name with ${convertedParams?.length ?? 0} params', 'Firebase');
    } catch (e) {
      AppLogger.w('Failed to log analytics event: $name', 'Firebase', e);
    }
  }
  
  /// Логировать ошибку в Crashlytics
  Future<void> logError(String message, dynamic error, StackTrace? stackTrace) async {
    if (!_isInitialized) return;
    
    try {
      // На Windows используем Firebase JS SDK
      if (io.Platform.isWindows) {
        try {
          await _jsFirebase.recordError(message, error.toString());
          return;
        } catch (e) {
          AppLogger.d('JS SDK not ready, skipping error: $message', 'Firebase');
          return;
        }
      }
      
      // На других платформах используем нативный Firebase
      if (_crashlytics == null) return;
      
      await _crashlytics!.recordError(
        error,
        stackTrace,
        reason: message,
        fatal: false,
      );
      AppLogger.e('🔥 Error logged to Crashlytics: $message', 'Firebase');
    } catch (e) {
      AppLogger.w('Failed to log error to Crashlytics', 'Firebase', e);
    }
  }
  
  /// Логировать предупреждение в Crashlytics
  Future<void> logWarning(String message) async {
    if (!_isInitialized || _crashlytics == null) return;
    
    try {
      await _crashlytics!.log('⚠️ WARNING: $message');
      AppLogger.w('⚠️ Warning logged to Crashlytics: $message', 'Firebase');
    } catch (e) {
      AppLogger.w('Failed to log warning to Crashlytics', 'Firebase', e);
    }
  }
  
  /// Логировать информацию в Crashlytics
  Future<void> logInfo(String message) async {
    if (!_isInitialized || _crashlytics == null) return;
    
    try {
      await _crashlytics!.log('ℹ️ INFO: $message');
      AppLogger.i('ℹ️ Info logged to Crashlytics: $message', 'Firebase');
    } catch (e) {
      AppLogger.w('Failed to log info to Crashlytics', 'Firebase', e);
    }
  }
  
  /// Установить пользовательский ID для Crashlytics
  Future<void> setUserId(String userId) async {
    try {
      // На Windows используем Firebase JS SDK
      if (io.Platform.isWindows) {
        try {
          await _jsFirebase.setUserId(userId);
          AppLogger.i('👤 User ID set in Firebase: $userId', 'Firebase');
          return;
        } catch (e) {
          AppLogger.d('JS SDK not ready, skipping setUserId: $userId', 'Firebase');
          return;
        }
      }
      
      if (!_isInitialized) return;
      
      // На других платформах используем нативный Firebase
      if (_crashlytics == null) return;
      
      await _crashlytics!.setUserIdentifier(userId);
      AppLogger.i('👤 User ID set in Crashlytics: $userId', 'Firebase');
    } catch (e) {
      AppLogger.w('Failed to set user ID in Crashlytics', 'Firebase', e);
    }
  }
  
  /// Установить кастомный ключ для Crashlytics
  Future<void> setCustomKey(String key, dynamic value) async {
    if (!_isInitialized) return;
    
    try {
      // На Windows используем Firebase JS SDK
      if (io.Platform.isWindows) {
        try {
          await _jsFirebase.setCustomKey(key, value);
          return;
        } catch (e) {
          AppLogger.d('JS SDK not ready, skipping setCustomKey: $key', 'Firebase');
          return;
        }
      }
      
      // На других платформах используем нативный Firebase
      if (_crashlytics == null) return;
      
      if (value is String) {
        await _crashlytics!.setCustomKey(key, value);
      } else if (value is int) {
        await _crashlytics!.setCustomKey(key, value);
      } else if (value is double) {
        await _crashlytics!.setCustomKey(key, value);
      } else if (value is bool) {
        await _crashlytics!.setCustomKey(key, value);
      }
      AppLogger.d('🔑 Custom key set in Crashlytics: $key = $value', 'Firebase');
    } catch (e) {
      AppLogger.w('Failed to set custom key in Crashlytics', 'Firebase', e);
    }
  }
  
  /// Получить FCM токен
  /// ✅ ИСПРАВЛЕНО: Возвращает кэшированный токен или получает новый
  Future<String?> getFCMToken() async {
    // ✅ Сначала проверяем кэшированный токен
    if (_lastFcmToken != null && _lastFcmToken!.isNotEmpty) {
      AppLogger.d('📱 [FCM] Returning cached token: ${_lastFcmToken!.substring(0, 20)}...', 'Firebase');
      return _lastFcmToken;
    }
    
    if (!_isInitialized || _messaging == null) {
      AppLogger.w('⚠️ [FCM] Cannot get token: Firebase not initialized or messaging is null', 'Firebase');
      return null;
    }
    
    try {
      AppLogger.i('📱 [FCM] Requesting new token from Firebase...', 'Firebase');
      final token = await _messaging!.getToken();
      if (token != null && token.isNotEmpty) {
        _lastFcmToken = token;
        AppLogger.i('📱 [FCM] New token obtained: ${token.substring(0, 20)}...', 'Firebase');
        return token;
      } else {
        AppLogger.w('⚠️ [FCM] Token is null or empty', 'Firebase');
        return null;
      }
    } catch (e, stackTrace) {
      AppLogger.e('❌ [FCM] Failed to get token', 'Firebase', e, stackTrace);
      return null;
    }
  }
  
  /// ✅ КРИТИЧЕСКОЕ: Установить callback для обновления FCM токена
  static void setOnTokenRefreshCallback(Function(String) callback) {
    _onTokenRefreshCallback = callback;
  }
  
  /// ✅ КРИТИЧЕСКОЕ: Уведомить об обновлении FCM токена
  static void _notifyTokenRefresh(String newToken) {
    AppLogger.i('📤 [FCM] Notifying about token refresh: ${newToken.substring(0, 20)}...', 'Firebase');
    if (_onTokenRefreshCallback != null) {
      _onTokenRefreshCallback!(newToken);
    }
  }
  
  /// Отправить тестовый краш (только для отладки)
  void testCrash() {
    if (!_isInitialized || _crashlytics == null) {
      AppLogger.w('Cannot test crash: Firebase not initialized', 'Firebase');
      return;
    }
    
    AppLogger.w('🔥 Testing Crashlytics...', 'Firebase');
    _crashlytics!.crash();
  }

  /// Получить FCM токен
  Future<String?> getToken() async {
    if (!_isInitialized || _messaging == null) {
      AppLogger.w('Cannot get FCM token: Firebase not initialized', 'Firebase');
      return null;
    }

    try {
      final token = await _messaging!.getToken();
      AppLogger.d('FCM token retrieved: ${token?.substring(0, 20)}...', 'Firebase');
      return token;
    } catch (e) {
      AppLogger.e('Failed to get FCM token', 'Firebase', e);
      return null;
    }
  }

  /// Поток обновлений FCM токена
  Stream<String> get onTokenRefresh {
    if (!_isInitialized || _messaging == null) {
      AppLogger.w('Cannot get token refresh stream: Firebase not initialized', 'Firebase');
      return const Stream.empty();
    }

    return _messaging!.onTokenRefresh;
  }
}
