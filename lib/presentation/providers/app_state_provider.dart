import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/app_lifecycle/services/app_state_service.dart';
import '../../core/utils/logger.dart';

/// ✅ НОВОЕ: Провайдер для AppStateService (singleton)
final appStateServiceProvider = Provider<AppStateService>((ref) {
  return AppStateService();
});

/// ✅ НОВОЕ: Инициализация AppStateService
final appStateInitProvider = FutureProvider<void>((ref) async {
  final appStateService = ref.watch(appStateServiceProvider);
  
  try {
    await appStateService.initialize();
    AppLogger.i('✅ App State Service initialized from provider', 'AppState');
  } catch (e, stackTrace) {
    AppLogger.e('Failed to initialize App State Service', 'AppState', e, stackTrace);
    rethrow;
  }
});

/// ✅ НОВОЕ: Получить сохраненные данные аутентификации
final savedAuthDataProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final appStateService = ref.watch(appStateServiceProvider);
  
  try {
    final authData = await appStateService.getAuthData();
    if (authData != null) {
      AppLogger.i('📱 Saved auth data found', 'AppState');
    }
    return authData;
  } catch (e) {
    AppLogger.e('Failed to get saved auth data', 'AppState', e);
    return null;
  }
});

/// ✅ НОВОЕ: Состояние приложения (foreground/background)
final appInForegroundProvider = StateProvider<bool>((ref) {
  final appStateService = ref.watch(appStateServiceProvider);
  return appStateService.getAppInForeground();
});

/// ✅ НОВОЕ: Текущий открытый чат
final currentChatIdProvider = StateProvider<String?>((ref) {
  final appStateService = ref.watch(appStateServiceProvider);
  return appStateService.getCurrentChatId();
});

/// ✅ НОВОЕ: Состояние WebSocket соединения
final webSocketStateProvider = StateProvider<bool>((ref) {
  final appStateService = ref.watch(appStateServiceProvider);
  return appStateService.wasWebSocketConnected();
});
