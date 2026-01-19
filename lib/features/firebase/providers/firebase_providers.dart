import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../services/firebase_core_service.dart';
import '../../../core/utils/logger.dart';

/// Провайдер для Firebase Core Service
final firebaseCoreServiceProvider = Provider<FirebaseCoreService>((ref) {
  return FirebaseCoreService.instance;
});

/// Провайдер для состояния инициализации Firebase
final firebaseInitializationProvider = FutureProvider<bool>((ref) async {
  final firebaseService = ref.read(firebaseCoreServiceProvider);
  
  try {
    await firebaseService.initialize();
    return firebaseService.isInitialized;
  } catch (e) {
    AppLogger.e('Firebase initialization failed in provider', 'Firebase', e);
    return false;
  }
});

/// Провайдер для Firebase Analytics
final firebaseAnalyticsProvider = Provider<FirebaseAnalytics?>((ref) {
  final firebaseService = ref.watch(firebaseCoreServiceProvider);
  return firebaseService.analytics;
});

/// Провайдер для Firebase Crashlytics
final firebaseCrashlyticsProvider = Provider<FirebaseCrashlytics?>((ref) {
  final firebaseService = ref.watch(firebaseCoreServiceProvider);
  return firebaseService.crashlytics;
});

/// Провайдер для Firebase Messaging
final firebaseMessagingProvider = Provider<FirebaseMessaging?>((ref) {
  final firebaseService = ref.watch(firebaseCoreServiceProvider);
  return firebaseService.messaging;
});

/// Провайдер для FCM токена
final fcmTokenProvider = FutureProvider<String?>((ref) async {
  final firebaseService = ref.read(firebaseCoreServiceProvider);
  
  // Ждем инициализации Firebase
  await ref.read(firebaseInitializationProvider.future);
  
  return await firebaseService.getFCMToken();
});

/// Провайдер для стрима обновлений FCM токена
final fcmTokenStreamProvider = StreamProvider<String>((ref) {
  final firebaseService = ref.read(firebaseCoreServiceProvider);
  
  final tokenStream = firebaseService.onTokenRefresh;
  if (tokenStream != null) {
    return tokenStream;
  } else {
    // Возвращаем пустой стрим если Messaging не инициализирован
    return const Stream.empty();
  }
});

/// Нотификатор для управления Firebase Analytics
class FirebaseAnalyticsNotifier extends StateNotifier<Map<String, dynamic>> {
  final FirebaseCoreService _firebaseService;

  FirebaseAnalyticsNotifier(this._firebaseService) : super({});

  /// Логирование события
  Future<void> logEvent(String name, Map<String, Object>? parameters) async {
    try {
      await _firebaseService.logEvent(name, parameters);
      
      // Обновляем состояние с последним событием
      state = {
        'lastEvent': name,
        'lastEventTime': DateTime.now().toIso8601String(),
        'lastEventParameters': parameters,
      };
    } catch (e) {
      AppLogger.e('Failed to log Analytics event: $e', 'Firebase');
    }
  }

  /// Установка ID пользователя
  Future<void> setUserId(String? userId) async {
    try {
      await _firebaseService.setUserId(userId);
      
      state = {
        ...state,
        'userId': userId,
        'userIdSetTime': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      AppLogger.e('Failed to set Analytics user ID: $e', 'Firebase');
    }
  }

  /// Установка пользовательского свойства
  Future<void> setUserProperty(String name, String? value) async {
    try {
      await _firebaseService.setUserProperty(name, value);
      
      final userProperties = Map<String, String>.from(state['userProperties'] ?? {});
      if (value != null) {
        userProperties[name] = value;
      } else {
        userProperties.remove(name);
      }
      
      state = {
        ...state,
        'userProperties': userProperties,
        'lastPropertySetTime': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      AppLogger.e('Failed to set Analytics user property: $e', 'Firebase');
    }
  }

  /// Логирование экрана
  Future<void> logScreenView(String screenName, String? screenClass) async {
    await logEvent('screen_view', {
      'screen_name': screenName,
      if (screenClass != null) 'screen_class': screenClass,
    });
  }

  /// Логирование входа пользователя
  Future<void> logLogin(String method) async {
    await logEvent('login', {
      'method': method,
    });
  }

  /// Логирование выхода пользователя
  Future<void> logLogout() async {
    await logEvent('logout', {});
  }
}

/// Провайдер для Firebase Analytics Notifier
final firebaseAnalyticsNotifierProvider = 
    StateNotifierProvider<FirebaseAnalyticsNotifier, Map<String, dynamic>>((ref) {
  final firebaseService = ref.read(firebaseCoreServiceProvider);
  return FirebaseAnalyticsNotifier(firebaseService);
});

/// Нотификатор для управления Firebase Crashlytics
class FirebaseCrashlyticsNotifier extends StateNotifier<Map<String, dynamic>> {
  final FirebaseCoreService _firebaseService;

  FirebaseCrashlyticsNotifier(this._firebaseService) : super({});

  /// Запись ошибки
  Future<void> recordError(dynamic exception, StackTrace? stackTrace, {bool fatal = false}) async {
    try {
      await _firebaseService.recordError(exception, stackTrace, fatal: fatal);
      
      state = {
        ...state,
        'lastErrorTime': DateTime.now().toIso8601String(),
        'lastErrorType': exception.runtimeType.toString(),
        'lastErrorFatal': fatal,
      };
    } catch (e) {
      AppLogger.e('Failed to record Crashlytics error: $e', 'Firebase');
    }
  }

  /// Установка пользовательского ключа
  Future<void> setCustomKey(String key, Object value) async {
    try {
      final crashlytics = _firebaseService.crashlytics;
      if (crashlytics != null) {
        await crashlytics.setCustomKey(key, value);
        
        final customKeys = Map<String, Object>.from(state['customKeys'] ?? {});
        customKeys[key] = value;
        
        state = {
          ...state,
          'customKeys': customKeys,
        };
      }
    } catch (e) {
      AppLogger.e('Failed to set Crashlytics custom key: $e', 'Firebase');
    }
  }

  /// Установка ID пользователя
  Future<void> setUserIdentifier(String identifier) async {
    try {
      final crashlytics = _firebaseService.crashlytics;
      if (crashlytics != null) {
        await crashlytics.setUserIdentifier(identifier);
        
        state = {
          ...state,
          'userIdentifier': identifier,
        };
      }
    } catch (e) {
      AppLogger.e('Failed to set Crashlytics user identifier: $e', 'Firebase');
    }
  }

  /// Логирование сообщения
  Future<void> log(String message) async {
    try {
      final crashlytics = _firebaseService.crashlytics;
      if (crashlytics != null) {
        await crashlytics.log(message);
      }
    } catch (e) {
      AppLogger.e('Failed to log Crashlytics message: $e', 'Firebase');
    }
  }
}

/// Провайдер для Firebase Crashlytics Notifier
final firebaseCrashlyticsNotifierProvider = 
    StateNotifierProvider<FirebaseCrashlyticsNotifier, Map<String, dynamic>>((ref) {
  final firebaseService = ref.read(firebaseCoreServiceProvider);
  return FirebaseCrashlyticsNotifier(firebaseService);
});

/// Нотификатор для управления Firebase Messaging
class FirebaseMessagingNotifier extends StateNotifier<Map<String, dynamic>> {
  final FirebaseCoreService _firebaseService;

  FirebaseMessagingNotifier(this._firebaseService) : super({});

  /// Получение FCM токена
  Future<String?> getToken() async {
    try {
      final token = await _firebaseService.getFCMToken();
      
      if (token != null) {
        state = {
          ...state,
          'token': token,
          'tokenReceivedTime': DateTime.now().toIso8601String(),
        };
      }
      
      return token;
    } catch (e) {
      AppLogger.e('Failed to get FCM token: $e', 'Firebase');
      return null;
    }
  }

  /// Подписка на топик
  Future<void> subscribeToTopic(String topic) async {
    try {
      final messaging = _firebaseService.messaging;
      if (messaging != null) {
        await messaging.subscribeToTopic(topic);
        
        final topics = List<String>.from(state['subscribedTopics'] ?? []);
        if (!topics.contains(topic)) {
          topics.add(topic);
        }
        
        state = {
          ...state,
          'subscribedTopics': topics,
        };
        
        AppLogger.i('📨 Subscribed to topic: $topic', 'Firebase');
      }
    } catch (e) {
      AppLogger.e('Failed to subscribe to topic: $e', 'Firebase');
    }
  }

  /// Отписка от топика
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      final messaging = _firebaseService.messaging;
      if (messaging != null) {
        await messaging.unsubscribeFromTopic(topic);
        
        final topics = List<String>.from(state['subscribedTopics'] ?? []);
        topics.remove(topic);
        
        state = {
          ...state,
          'subscribedTopics': topics,
        };
        
        AppLogger.i('📨 Unsubscribed from topic: $topic', 'Firebase');
      }
    } catch (e) {
      AppLogger.e('Failed to unsubscribe from topic: $e', 'Firebase');
    }
  }
}

/// Провайдер для Firebase Messaging Notifier
final firebaseMessagingNotifierProvider = 
    StateNotifierProvider<FirebaseMessagingNotifier, Map<String, dynamic>>((ref) {
  final firebaseService = ref.read(firebaseCoreServiceProvider);
  return FirebaseMessagingNotifier(firebaseService);
});