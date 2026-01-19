import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/firebase/services/firebase_service.dart';
import '../../core/utils/logger.dart';

/// Firebase сервис провайдер (singleton)
final firebaseServiceProvider = Provider<FirebaseService>((ref) {
  return FirebaseService();
});

/// Инициализация Firebase
final firebaseInitProvider = FutureProvider<void>((ref) async {
  final firebaseService = ref.watch(firebaseServiceProvider);
  
  try {
    AppLogger.i('🔥 Initializing Firebase from provider...', 'Firebase');
    await firebaseService.initialize();
    AppLogger.i('✅ Firebase initialized successfully from provider', 'Firebase');
  } catch (e, stackTrace) {
    AppLogger.e('Failed to initialize Firebase from provider', 'Firebase', e, stackTrace);
    rethrow;
  }
});

/// Получить FCM токен
final fcmTokenProvider = FutureProvider<String?>((ref) async {
  final firebaseService = ref.watch(firebaseServiceProvider);
  
  try {
    final token = await firebaseService.getFCMToken();
    if (token != null) {
      AppLogger.i('📱 FCM Token obtained: ${token.substring(0, 20)}...', 'Firebase');
    }
    return token;
  } catch (e) {
    AppLogger.e('Failed to get FCM token', 'Firebase', e);
    return null;
  }
});

/// Логировать событие в Analytics
final analyticsEventProvider = Provider<Function(String, Map<String, dynamic>?)>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  
  return (String eventName, Map<String, dynamic>? parameters) async {
    try {
      await firebaseService.logEvent(eventName, parameters);
    } catch (e) {
      AppLogger.e('Failed to log analytics event: $eventName', 'Firebase', e);
    }
  };
});

/// Логировать ошибку в Crashlytics
final crashlyticsErrorProvider = Provider<Function(String, dynamic, StackTrace?)>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  
  return (String message, dynamic error, StackTrace? stackTrace) async {
    try {
      await firebaseService.logError(message, error, stackTrace);
    } catch (e) {
      AppLogger.e('Failed to log error to Crashlytics', 'Firebase', e);
    }
  };
});

/// Установить пользовательский ID для Crashlytics
final crashlyticsUserIdProvider = Provider<Function(String)>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  
  return (String userId) async {
    try {
      await firebaseService.setUserId(userId);
    } catch (e) {
      AppLogger.e('Failed to set user ID in Crashlytics', 'Firebase', e);
    }
  };
});

/// Установить кастомный ключ для Crashlytics
final crashlyticsCustomKeyProvider = Provider<Function(String, dynamic)>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  
  return (String key, dynamic value) async {
    try {
      await firebaseService.setCustomKey(key, value);
    } catch (e) {
      AppLogger.e('Failed to set custom key in Crashlytics', 'Firebase', e);
    }
  };
});
