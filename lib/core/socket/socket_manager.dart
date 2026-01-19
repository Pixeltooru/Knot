import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:talker/talker.dart';

import 'socket_config.dart';
import 'socket_events.dart';
import 'socket_service.dart';
import 'socket_state.dart';

/// Менеджер для управления Socket.IO подключениями и событиями
class SocketManager {
  static SocketManager? _instance;
  static SocketManager get instance => _instance ??= SocketManager._();
  
  SocketManager._();
  
  final SocketService _socketService = SocketService.instance;
  final Talker _logger = Talker();
  
  /// Подписки на события
  final Map<String, List<Function(dynamic)>> _eventSubscriptions = {};
  
  /// Таймеры для переподключения
  Timer? _reconnectTimer;
  
  /// Инициализация менеджера
  Future<void> initialize(SocketConfig config) async {
    _log('Инициализация SocketManager');
    
    await _socketService.initialize(config);
    _setupGlobalEventListeners();
  }
  
  /// Подключение с автоматической аутентификацией
  Future<void> connectAndAuthenticate({
    required String token,
    String? userId,
  }) async {
    try {
      _log('Подключение и аутентификация...');
      
      // Подключаемся к серверу
      await _socketService.connect(token: token);
      
      // Ждем подключения
      await _waitForConnection();
      
      // Аутентифицируемся
      await _socketService.authenticate(token, userId: userId);
      
      _log('Подключение и аутентификация успешны');
      
    } catch (e) {
      _log('Ошибка подключения и аутентификации: $e');
      rethrow;
    }
  }
  
  /// Ожидание подключения
  Future<void> _waitForConnection({Duration timeout = const Duration(seconds: 30)}) async {
    final completer = Completer<void>();
    late StreamSubscription subscription;
    
    subscription = _socketService.stateStream.listen((state) {
      if (state.isConnected) {
        subscription.cancel();
        completer.complete();
      } else if (state.connectionState == SocketConnectionState.error) {
        subscription.cancel();
        completer.completeError(Exception(state.error ?? 'Ошибка подключения'));
      }
    });
    
    // Таймаут
    Timer(timeout, () {
      if (!completer.isCompleted) {
        subscription.cancel();
        completer.completeError(TimeoutException('Таймаут подключения', timeout));
      }
    });
    
    return completer.future;
  }
  
  /// Подписка на событие с автоматической отпиской
  StreamSubscription<T> subscribe<T>(
    String event,
    void Function(T data) callback, {
    bool Function(T data)? where,
  }) {
    _log('Подписка на событие: $event');
    
    late StreamController<T> controller;
    late StreamSubscription subscription;
    
    void eventHandler(dynamic data) {
      try {
        final typedData = data as T;
        if (where == null || where(typedData)) {
          controller.add(typedData);
        }
      } catch (e) {
        _log('Ошибка обработки события $event: $e');
        controller.addError(e);
      }
    }
    
    controller = StreamController<T>(
      onListen: () {
        _socketService.on(event, eventHandler);
        _addEventSubscription(event, eventHandler);
      },
      onCancel: () {
        _socketService.off(event, eventHandler);
        _removeEventSubscription(event, eventHandler);
        controller.close();
      },
    );
    
    subscription = controller.stream.listen(callback);
    
    return subscription as StreamSubscription<T>;
  }
  
  /// Подписка на сообщения в чате
  StreamSubscription<Map<String, dynamic>> subscribeToChat(
    String chatId,
    void Function(Map<String, dynamic> message) onMessage,
  ) {
    return subscribe<Map<String, dynamic>>(
      SocketEvents.newMessage,
      onMessage,
      where: (data) => data['chatId'] == chatId,
    );
  }
  
  /// Подписка на статус пользователей
  StreamSubscription<Map<String, dynamic>> subscribeToUserStatus(
    void Function(Map<String, dynamic> status) onStatusChange,
  ) {
    final subscription1 = subscribe<Map<String, dynamic>>(
      SocketEvents.userOnline,
      onStatusChange,
    );
    
    final subscription2 = subscribe<Map<String, dynamic>>(
      SocketEvents.userOffline,
      onStatusChange,
    );
    
    // Возвращаем комбинированную подписку
    return _CombinedStreamSubscription([subscription1, subscription2]);
  }
  
  /// Подписка на индикаторы печати
  StreamSubscription<Map<String, dynamic>> subscribeToTyping(
    String chatId,
    void Function(Map<String, dynamic> typing) onTyping,
  ) {
    final subscription1 = subscribe<Map<String, dynamic>>(
      SocketEvents.userTyping,
      onTyping,
      where: (data) => data['chatId'] == chatId,
    );
    
    final subscription2 = subscribe<Map<String, dynamic>>(
      SocketEvents.userStoppedTyping,
      onTyping,
      where: (data) => data['chatId'] == chatId,
    );
    
    return _CombinedStreamSubscription([subscription1, subscription2]);
  }
  
  /// Автоматическое переподключение
  void _setupAutoReconnect() {
    _socketService.stateStream.listen((state) {
      if (state.connectionState == SocketConnectionState.error && 
          state.shouldReconnect) {
        _scheduleReconnect();
      }
    });
  }
  
  /// Планирование переподключения
  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    
    final delay = Duration(
      milliseconds: _socketService.currentState.reconnectAttempts * 1000,
    );
    
    _log('Планирование переподключения через ${delay.inSeconds} секунд');
    
    _reconnectTimer = Timer(delay, () async {
      try {
        _log('Попытка переподключения...');
        await _socketService.connect();
      } catch (e) {
        _log('Ошибка переподключения: $e');
      }
    });
  }
  
  /// Настройка глобальных слушателей событий
  void _setupGlobalEventListeners() {
    _log('Настройка глобальных слушателей событий');
    
    // Автоматическое переподключение
    _setupAutoReconnect();
    
    // Обработка системных сообщений
    _socketService.on(SocketEvents.serverMessage, (data) {
      _log('Системное сообщение: $data');
    });
    
    // Обработка уведомлений
    _socketService.on(SocketEvents.notification, (data) {
      _log('Уведомление: $data');
      // TODO: Показать уведомление пользователю
    });
  }
  
  /// Добавление подписки на событие
  void _addEventSubscription(String event, Function(dynamic) callback) {
    _eventSubscriptions[event] ??= [];
    _eventSubscriptions[event]!.add(callback);
  }
  
  /// Удаление подписки на событие
  void _removeEventSubscription(String event, Function(dynamic) callback) {
    _eventSubscriptions[event]?.remove(callback);
    if (_eventSubscriptions[event]?.isEmpty == true) {
      _eventSubscriptions.remove(event);
    }
  }
  
  /// Получение сервиса сокета
  SocketService get socketService => _socketService;
  
  /// Получение текущего состояния
  SocketState get currentState => _socketService.currentState;
  
  /// Проверка подключения
  bool get isConnected => _socketService.isConnected;
  
  /// Проверка аутентификации
  bool get isAuthenticated => _socketService.isAuthenticated;
  
  /// Логирование
  void _log(String message) {
    if (kDebugMode) {
      _logger.info('[SocketManager] $message');
    }
  }
  
  /// Освобождение ресурсов
  void dispose() {
    _log('Освобождение ресурсов SocketManager');
    
    _reconnectTimer?.cancel();
    _eventSubscriptions.clear();
    _socketService.dispose();
    
    _instance = null;
  }
}

/// Класс для комбинирования нескольких подписок
class _CombinedStreamSubscription<T> implements StreamSubscription<T> {
  final List<StreamSubscription<T>> _subscriptions;
  
  _CombinedStreamSubscription(this._subscriptions);
  
  @override
  Future<void> cancel() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
  }
  
  @override
  void onData(void Function(T data)? handleData) {
    for (final subscription in _subscriptions) {
      subscription.onData(handleData);
    }
  }
  
  @override
  void onError(Function? handleError) {
    for (final subscription in _subscriptions) {
      subscription.onError(handleError);
    }
  }
  
  @override
  void onDone(void Function()? handleDone) {
    for (final subscription in _subscriptions) {
      subscription.onDone(handleDone);
    }
  }
  
  @override
  void pause([Future<void>? resumeSignal]) {
    for (final subscription in _subscriptions) {
      subscription.pause(resumeSignal);
    }
  }
  
  @override
  void resume() {
    for (final subscription in _subscriptions) {
      subscription.resume();
    }
  }
  
  @override
  bool get isPaused => _subscriptions.any((s) => s.isPaused);
  
  @override
  Future<E> asFuture<E>([E? futureValue]) {
    return _subscriptions.first.asFuture(futureValue);
  }
}