import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../../core/utils/logger.dart';
import '../models/notification_action.dart';

class NativeNotificationService {
  static final NativeNotificationService _instance = NativeNotificationService._internal();
  factory NativeNotificationService() => _instance;
  NativeNotificationService._internal();
  
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;
  bool _permissionsGranted = false;
  // TODO: Implement notification callbacks when needed
  // Function(String chatId, String? chatName)? _onNavigateToChat;
  // Function(String messageId, String chatId)? _onMarkAsRead;
  // Function(String chatId, String? chatName)? _onReply;
  
  bool get isSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  bool get isInitialized => _isInitialized;
  bool get hasPermissions => _permissionsGranted;
  
  // TODO: Implement callback setters when needed
  // void setNavigationCallback(Function(String chatId, String? chatName) callback) {
  //   _onNavigateToChat = callback;
  // }
  
  // void setMarkAsReadCallback(Function(String messageId, String chatId) callback) {
  //   _onMarkAsRead = callback;
  // }
  
  // void setReplyCallback(Function(String chatId, String? chatName) callback) {
  //   _onReply = callback;
  // }
  
  Future<void> initialize() async {
    if (!isSupported || _isInitialized) return;
    
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(initSettings);

      if (Platform.isAndroid) {
        final androidImpl = _localNotifications
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        
        if (androidImpl != null) {
          try {
            final permissionGranted = await androidImpl.requestNotificationsPermission();
            _permissionsGranted = permissionGranted ?? false;
          } catch (e) {
            _permissionsGranted = true;
          }
          
          const androidChannel = AndroidNotificationChannel(
            'mvp_messages',
            'Messages',
            description: 'Notifications for new messages',
            importance: Importance.high,
          );
              
          await androidImpl.createNotificationChannel(androidChannel);
        }
      }
      
      _isInitialized = true;
      AppLogger.i('Native notification service initialized', 'NativeNotification');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to initialize native notifications', 'NativeNotification', e, stackTrace);
    }
  }
  
  Future<bool> requestPermissions() async {
    if (!isSupported) return false;
    
    try {
      if (Platform.isAndroid) {
        final androidImpl = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        if (androidImpl == null) return false;
        
        final granted = await androidImpl.requestNotificationsPermission();
        _permissionsGranted = granted ?? false;
        return _permissionsGranted;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  Future<void> showMessageWithActions({
    required String senderName,
    required String message,
    String? senderAvatar,
    required String chatId,
    String? messageId,
    String? deepLink,
    List<NotificationAction>? actions,
  }) async {
    if (!isSupported || !_isInitialized) return;
    
    try {
      final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final payload = '$chatId|$senderName|$messageId';
      
      await _localNotifications.show(
        notificationId,
        senderName,
        message,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'mvp_messages',
            'Messages',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: payload,
      );
      
      AppLogger.i('Notification shown', 'NativeNotification');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to show notification', 'NativeNotification', e, stackTrace);
    }
  }
  
  /// Reload notification settings
  Future<void> reloadSettings() async {
    if (!isSupported) return;
    
    try {
      AppLogger.d('Reloading notification settings', 'NativeNotification');
      // Здесь можно перезагрузить настройки из SharedPreferences или другого хранилища
    } catch (e, stackTrace) {
      AppLogger.e('Failed to reload notification settings', 'NativeNotification', e, stackTrace);
    }
  }
  
  /// Show a simple notification
  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
    String? imageUrl,
  }) async {
    if (!isSupported || !_isInitialized) return;
    
    try {
      final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      await _localNotifications.show(
        notificationId,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'mvp_messages',
            'Messages',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: payload,
      );
      
      AppLogger.i('Simple notification shown', 'NativeNotification');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to show simple notification', 'NativeNotification', e, stackTrace);
    }
  }
  
  /// Show a message notification
  Future<void> showMessage({
    required String senderName,
    required String message,
    required String chatId,
    String? senderAvatar,
    String? chatName,
    String? messageId,
  }) async {
    try {
      final payloadParts = <String>[chatId];
      payloadParts.add(chatName ?? '');
      payloadParts.add(messageId ?? '');
      final payload = payloadParts.join('|');
      
      await showNotification(
        title: senderName,
        body: message,
        payload: payload,
        imageUrl: senderAvatar,
      );
      
      AppLogger.i('Message notification shown from $senderName', 'NativeNotification');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to show message notification', 'NativeNotification', e, stackTrace);
    }
  }
}