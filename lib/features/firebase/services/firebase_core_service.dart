import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../../core/utils/logger.dart';
import '../../../firebase_options.dart';

/// Основной сервис Firebase для инициализации и управления
class FirebaseCoreService {
  static FirebaseCoreService? _instance;
  static FirebaseCoreService get instance => _instance ??= FirebaseCoreService._();
  
  FirebaseCoreService._();

  bool _isInitialized = false;
  FirebaseAnalytics? _analytics;
  FirebaseCrashlytics? _crashlytics;
  FirebaseMessaging? _messaging;

  bool get isInitialized => _isInitialized;
  FirebaseAnalytics? get analytics => _analytics;
  FirebaseCrashlytics? get crashlytics => _crashlytics;
  FirebaseMessaging? get messaging => _messaging;

  /// Инициализация Firebase
  Future<void> initialize() async {
    try {
      if (_isInitialized) {
        AppLogger.i('🔥 Firebase already initialized', 'Firebase');
        return;
      }

      AppLogger.i('🔥 Initializing Firebase...', 'Firebase');

      // Проверяем поддержку платформы
      if (!_isPlatformSupported()) {
        AppLogger.w('⚠️ Firebase not supported on this platform', 'Firebase');
        return;
      }

      // Инициализируем Firebase Core
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Убираем лишний лог
      // AppLogger.i('✅ Firebase Core initialized', 'Firebase');

      // Инициализируем Analytics (поддерживается на всех платформах)
      await _initializeAnalytics();

      // Инициализируем Crashlytics (не поддерживается на Web и Desktop)
      if (!kIsWeb && (io.Platform.isAndroid || io.Platform.isIOS)) {
        await _initializeCrashlytics();
      }

      // Инициализируем Messaging (не поддерживается на Desktop)
      if (!kIsWeb || io.Platform.isAndroid || io.Platform.isIOS) {
        await _initializeMessaging();
      }

      _isInitialized = true;
      AppLogger.i('✅ Firebase initialization completed', 'Firebase');

    } catch (e, stackTrace) {
      AppLogger.e('❌ Firebase initialization failed', 'Firebase', e, stackTrace);
      // Не выбрасываем ошибку - приложение должно работать без Firebase
    }
  }

  /// Проверка поддержки платформы
  bool _isPlatformSupported() {
    if (kIsWeb) return true;
    if (io.Platform.isAndroid || io.Platform.isIOS) return true;
    
    // На Windows/macOS/Linux Firebase поддерживается частично
    if (io.Platform.isWindows || io.Platform.isMacOS || io.Platform.isLinux) {
      return true; // Analytics работает
    }
    
    return false;
  }

  /// Инициализация Analytics
  Future<void> _initializeAnalytics() async {
    try {
      _analytics = FirebaseAnalytics.instance;
      
      // Включаем сбор данных
      await _analytics!.setAnalyticsCollectionEnabled(true);
      
      AppLogger.i('📊 Firebase Analytics initialized', 'Firebase');
    } catch (e) {
      AppLogger.w('Failed to initialize Analytics: $e', 'Firebase');
    }
  }

  /// Инициализация Crashlytics
  Future<void> _initializeCrashlytics() async {
    try {
      _crashlytics = FirebaseCrashlytics.instance;
      
      // Включаем автоматический сбор crash-отчетов
      await _crashlytics!.setCrashlyticsCollectionEnabled(true);
      
      // Устанавливаем обработчик Flutter ошибок
      FlutterError.onError = (errorDetails) {
        _crashlytics!.recordFlutterFatalError(errorDetails);
      };
      
      // Устанавливаем обработчик асинхронных ошибок
      PlatformDispatcher.instance.onError = (error, stack) {
        _crashlytics!.recordError(error, stack, fatal: true);
        return true;
      };
      
      AppLogger.i('💥 Firebase Crashlytics initialized', 'Firebase');
    } catch (e) {
      AppLogger.w('Failed to initialize Crashlytics: $e', 'Firebase');
    }
  }

  /// Инициализация Messaging
  Future<void> _initializeMessaging() async {
    try {
      _messaging = FirebaseMessaging.instance;
      
      // Запрашиваем разрешения на уведомления
      final settings = await _messaging!.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      
      AppLogger.i('📱 Notification permissions: ${settings.authorizationStatus}', 'Firebase');
      
      // Получаем FCM токен
      final token = await _messaging!.getToken();
      if (token != null) {
        AppLogger.i('🔑 FCM Token received (${token.length} chars)', 'Firebase');
      }
      
      AppLogger.i('📨 Firebase Messaging initialized', 'Firebase');
    } catch (e) {
      AppLogger.w('Failed to initialize Messaging: $e', 'Firebase');
    }
  }

  /// Логирование события в Analytics
  Future<void> logEvent(String name, Map<String, Object>? parameters) async {
    try {
      if (_analytics != null) {
        await _analytics!.logEvent(
          name: name,
          parameters: parameters,
        );
        AppLogger.d('📊 Analytics event logged: $name', 'Firebase');
      }
    } catch (e) {
      AppLogger.w('Failed to log Analytics event: $e', 'Firebase');
    }
  }

  /// Установка пользователя в Analytics
  Future<void> setUserId(String? userId) async {
    try {
      if (_analytics != null) {
        await _analytics!.setUserId(id: userId);
        AppLogger.d('👤 Analytics user ID set: ${userId != null ? "***" : "null"}', 'Firebase');
      }
    } catch (e) {
      AppLogger.w('Failed to set Analytics user ID: $e', 'Firebase');
    }
  }

  /// Установка пользовательского свойства в Analytics
  Future<void> setUserProperty(String name, String? value) async {
    try {
      if (_analytics != null) {
        await _analytics!.setUserProperty(name: name, value: value);
        AppLogger.d('🏷️ Analytics user property set: $name', 'Firebase');
      }
    } catch (e) {
      AppLogger.w('Failed to set Analytics user property: $e', 'Firebase');
    }
  }

  /// Запись ошибки в Crashlytics
  Future<void> recordError(dynamic exception, StackTrace? stackTrace, {bool fatal = false}) async {
    try {
      if (_crashlytics != null) {
        await _crashlytics!.recordError(exception, stackTrace, fatal: fatal);
        AppLogger.d('💥 Error recorded to Crashlytics', 'Firebase');
      }
    } catch (e) {
      AppLogger.w('Failed to record error to Crashlytics: $e', 'Firebase');
    }
  }

  /// Получение FCM токена
  Future<String?> getFCMToken() async {
    try {
      if (_messaging != null) {
        return await _messaging!.getToken();
      }
      return null;
    } catch (e) {
      AppLogger.w('Failed to get FCM token: $e', 'Firebase');
      return null;
    }
  }

  /// Подписка на обновления FCM токена
  Stream<String>? get onTokenRefresh {
    return _messaging?.onTokenRefresh;
  }

  /// Освобождение ресурсов
  void dispose() {
    _analytics = null;
    _crashlytics = null;
    _messaging = null;
    _isInitialized = false;
    AppLogger.i('🔥 Firebase services disposed', 'Firebase');
  }
}