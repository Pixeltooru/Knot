import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/logger.dart';

/// Состояние приложения для адаптивной оптимизации
enum AppState {
  foregroundActive,    // Приложение активно используется
  foregroundIdle,      // Приложение на переднем плане, но неактивно (>30 сек без взаимодействия)
  backgroundRecent,    // В фоне менее 5 минут
  backgroundLong,      // В фоне более 5 минут
  backgroundSleep,     // В фоне более 30 минут
}

/// Конфигурация для каждого состояния приложения
class AppStateConfig {
  final Duration pingInterval;
  final Duration reconnectDelay;
  final bool enableWebSocket;
  final bool enablePushOnly;
  final bool enableBackgroundSync;
  final double networkActivityMultiplier;

  const AppStateConfig({
    required this.pingInterval,
    required this.reconnectDelay,
    required this.enableWebSocket,
    required this.enablePushOnly,
    required this.enableBackgroundSync,
    required this.networkActivityMultiplier,
  });
}

/// Адаптивный менеджер состояния приложения
class AdaptiveAppStateManager with WidgetsBindingObserver {
  static final AdaptiveAppStateManager _instance = AdaptiveAppStateManager._internal();
  factory AdaptiveAppStateManager() => _instance;
  AdaptiveAppStateManager._internal();

  /// Конфигурации для разных состояний
  static const Map<AppState, AppStateConfig> _configs = {
    AppState.foregroundActive: AppStateConfig(
      pingInterval: Duration(seconds: 30),
      reconnectDelay: Duration(seconds: 2),
      enableWebSocket: true,
      enablePushOnly: false,
      enableBackgroundSync: true,
      networkActivityMultiplier: 1.0,
    ),
    AppState.foregroundIdle: AppStateConfig(
      pingInterval: Duration(seconds: 60),
      reconnectDelay: Duration(seconds: 5),
      enableWebSocket: true,
      enablePushOnly: false,
      enableBackgroundSync: true,
      networkActivityMultiplier: 0.7,
    ),
    AppState.backgroundRecent: AppStateConfig(
      pingInterval: Duration(seconds: 90),
      reconnectDelay: Duration(seconds: 10),
      enableWebSocket: true,
      enablePushOnly: false,
      enableBackgroundSync: false,
      networkActivityMultiplier: 0.3,
    ),
    AppState.backgroundLong: AppStateConfig(
      pingInterval: Duration(minutes: 5),
      reconnectDelay: Duration(seconds: 30),
      enableWebSocket: false,
      enablePushOnly: true,
      enableBackgroundSync: false,
      networkActivityMultiplier: 0.1,
    ),
    AppState.backgroundSleep: AppStateConfig(
      pingInterval: Duration(minutes: 10),
      reconnectDelay: Duration(minutes: 2),
      enableWebSocket: false,
      enablePushOnly: true,
      enableBackgroundSync: false,
      networkActivityMultiplier: 0.05,
    ),
  };

  AppState _currentState = AppState.foregroundActive;
  AppLifecycleState? _lastLifecycleState;
  DateTime _lastUserInteraction = DateTime.now();
  DateTime _backgroundTime = DateTime.now();
  
  Timer? _idleTimer;
  Timer? _backgroundTimer;
  
  final StreamController<AppState> _stateController = StreamController<AppState>.broadcast();
  final StreamController<AppStateConfig> _configController = StreamController<AppStateConfig>.broadcast();

  bool _hasActiveChats = false;
  bool _isInitialized = false;

  /// Поток изменений состояния приложения
  Stream<AppState> get stateStream => _stateController.stream;

  /// Поток изменений конфигурации
  Stream<AppStateConfig> get configStream => _configController.stream;

  /// Текущее состояние приложения
  AppState get currentState => _currentState;

  /// Текущая конфигурация
  AppStateConfig get currentConfig => _configs[_currentState]!;

  /// Есть ли активные чаты
  bool get hasActiveChats => _hasActiveChats;

  /// Инициализация менеджера
  void initialize() {
    if (_isInitialized) return;

    WidgetsBinding.instance.addObserver(this);
    _updateUserInteraction();
    _startIdleTimer();
    _isInitialized = true;

    AppLogger.i('📱 [APP_STATE] Adaptive app state manager initialized', 'AppStateManager');
  }

  /// Обновление информации о пользовательском взаимодействии
  void updateUserInteraction() {
    _updateUserInteraction();
  }

  /// Установка наличия активных чатов
  void setHasActiveChats(bool hasActiveChats) {
    if (_hasActiveChats != hasActiveChats) {
      _hasActiveChats = hasActiveChats;
      AppLogger.d('📱 [APP_STATE] Active chats changed: $hasActiveChats', 'AppStateManager');
      _evaluateState();
    }
  }

  /// Обработка изменений жизненного цикла приложения
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    AppLogger.i('📱 [APP_STATE] Lifecycle changed: $_lastLifecycleState -> $state', 'AppStateManager');
    
    _lastLifecycleState = state;

    switch (state) {
      case AppLifecycleState.resumed:
        _onAppResumed();
        break;
      case AppLifecycleState.paused:
        _onAppPaused();
        break;
      case AppLifecycleState.inactive:
        _onAppInactive();
        break;
      case AppLifecycleState.detached:
        _onAppDetached();
        break;
      case AppLifecycleState.hidden:
        _onAppHidden();
        break;
    }
  }

  /// Приложение возобновлено
  void _onAppResumed() {
    _updateUserInteraction();
    _startIdleTimer();
    _backgroundTimer?.cancel();
    _backgroundTimer = null;
    _evaluateState();
  }

  /// Приложение приостановлено
  void _onAppPaused() {
    _backgroundTime = DateTime.now();
    _idleTimer?.cancel();
    _idleTimer = null;
    _startBackgroundTimer();
    _evaluateState();
  }

  /// Приложение неактивно
  void _onAppInactive() {
    // Обычно кратковременное состояние, не меняем логику
  }

  /// Приложение отключено
  void _onAppDetached() {
    _onAppPaused(); // Обрабатываем как паузу
  }

  /// Приложение скрыто (iOS 13+)
  void _onAppHidden() {
    _onAppPaused(); // Обрабатываем как паузу
  }

  /// Обновление времени последнего взаимодействия
  void _updateUserInteraction() {
    _lastUserInteraction = DateTime.now();
    
    // Если мы были в idle состоянии, возвращаемся к активному
    if (_currentState == AppState.foregroundIdle) {
      _evaluateState();
    }
    
    _restartIdleTimer();
  }

  /// Запуск таймера бездействия
  void _startIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(Duration(seconds: 30), () {
      AppLogger.d('📱 [APP_STATE] User idle timeout', 'AppStateManager');
      _evaluateState();
    });
  }

  /// Перезапуск таймера бездействия
  void _restartIdleTimer() {
    if (_lastLifecycleState == AppLifecycleState.resumed) {
      _startIdleTimer();
    }
  }

  /// Запуск таймера фонового режима
  void _startBackgroundTimer() {
    _backgroundTimer?.cancel();
    
    // Таймер для перехода в backgroundLong (5 минут)
    _backgroundTimer = Timer(Duration(minutes: 5), () {
      AppLogger.d('📱 [APP_STATE] Background long timeout', 'AppStateManager');
      _evaluateState();
      
      // Таймер для перехода в backgroundSleep (30 минут)
      _backgroundTimer = Timer(Duration(minutes: 25), () {
        AppLogger.d('📱 [APP_STATE] Background sleep timeout', 'AppStateManager');
        _evaluateState();
      });
    });
  }

  /// Оценка текущего состояния приложения
  void _evaluateState() {
    final now = DateTime.now();
    AppState newState;

    if (_lastLifecycleState == AppLifecycleState.resumed) {
      // Приложение на переднем плане
      final timeSinceInteraction = now.difference(_lastUserInteraction);
      
      if (timeSinceInteraction < Duration(seconds: 30)) {
        newState = AppState.foregroundActive;
      } else {
        newState = AppState.foregroundIdle;
      }
    } else {
      // Приложение в фоне
      final timeInBackground = now.difference(_backgroundTime);
      
      if (timeInBackground < Duration(minutes: 5)) {
        newState = AppState.backgroundRecent;
      } else if (timeInBackground < Duration(minutes: 30)) {
        newState = AppState.backgroundLong;
      } else {
        newState = AppState.backgroundSleep;
      }
    }

    _updateState(newState);
  }

  /// Обновление состояния
  void _updateState(AppState newState) {
    if (newState != _currentState) {
      final oldState = _currentState;
      _currentState = newState;
      
      AppLogger.i('📱 [APP_STATE] State changed: $oldState -> $newState', 'AppStateManager');
      
      _stateController.add(newState);
      _configController.add(currentConfig);
      
      _logStateTransition(oldState, newState);
    }
  }

  /// Логирование перехода состояния
  void _logStateTransition(AppState oldState, AppState newState) {
    final config = currentConfig;
    
    AppLogger.i('📱 [APP_STATE] Configuration updated:', 'AppStateManager');
    AppLogger.i('  - Ping interval: ${config.pingInterval.inSeconds}s', 'AppStateManager');
    AppLogger.i('  - WebSocket enabled: ${config.enableWebSocket}', 'AppStateManager');
    AppLogger.i('  - Push only: ${config.enablePushOnly}', 'AppStateManager');
    AppLogger.i('  - Network multiplier: ${config.networkActivityMultiplier}', 'AppStateManager');
  }

  /// Принудительная установка состояния (для тестирования)
  void forceState(AppState state) {
    AppLogger.w('📱 [APP_STATE] Force state: $state', 'AppStateManager');
    _updateState(state);
  }

  /// Получение статистики
  Map<String, dynamic> getStatistics() {
    final now = DateTime.now();
    
    return {
      'current_state': _currentState.toString(),
      'lifecycle_state': _lastLifecycleState?.toString(),
      'has_active_chats': _hasActiveChats,
      'time_since_interaction_seconds': now.difference(_lastUserInteraction).inSeconds,
      'time_in_background_seconds': _lastLifecycleState != AppLifecycleState.resumed
          ? now.difference(_backgroundTime).inSeconds
          : 0,
      'current_config': {
        'ping_interval_seconds': currentConfig.pingInterval.inSeconds,
        'enable_websocket': currentConfig.enableWebSocket,
        'enable_push_only': currentConfig.enablePushOnly,
        'network_multiplier': currentConfig.networkActivityMultiplier,
      },
    };
  }

  /// Остановка менеджера
  void dispose() {
    if (!_isInitialized) return;

    WidgetsBinding.instance.removeObserver(this);
    _idleTimer?.cancel();
    _backgroundTimer?.cancel();
    _stateController.close();
    _configController.close();
    _isInitialized = false;

    AppLogger.i('📱 [APP_STATE] Adaptive app state manager disposed', 'AppStateManager');
  }
}