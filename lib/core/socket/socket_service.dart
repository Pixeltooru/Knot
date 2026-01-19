import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:talker/talker.dart';

import 'socket_config.dart';
import 'socket_events.dart';
import 'socket_state.dart';

/// Основной сервис для работы с Socket.IO
class SocketService {
  static SocketService? _instance;
  static SocketService get instance => _instance ??= SocketService._();
  
  SocketService._();
  
  io.Socket? _socket;
  SocketConfig? _config;
  final Talker _logger = Talker();
  
  /// Контроллер состояния сокета
  final StreamController<SocketState> _stateController = 
      StreamController<SocketState>.broadcast();
  
  /// Контроллер для входящих сообщений
  final StreamController<Map<String, dynamic>> _messageController = 
      StreamController<Map<String, dynamic>>.broadcast();
  
  /// Контроллер для событий
  final StreamController<SocketEvent> _eventController = 
      StreamController<SocketEvent>.broadcast();
  
  /// Текущее состояние
  SocketState _currentState = const SocketState();
  
  /// Геттеры для стримов
  Stream<SocketState> get stateStream => _stateController.stream;
  Stream<Map<String, dynamic>> get messageStream => _messageController.stream;
  Stream<SocketEvent> get eventStream => _eventController.stream;
  
  /// Геттеры для состояния
  SocketState get currentState => _currentState;
  bool get isConnected => _currentState.isConnected;
  bool get isAuthenticated => _currentState.isAuthenticated;
  bool get canSendMessages => _currentState.canSendMessages;
  
  /// Инициализация сервиса
  Future<void> initialize(SocketConfig config) async {
    _config = config;
    _log('Инициализация Socket.IO сервиса');
    _log('Server URL: ${config.serverUrl}');
    _log('Namespace: ${config.namespace}');
    
    if (config.autoConnect) {
      await connect();
    }
  }
  
  /// Подключение к серверу
  Future<void> connect({String? token}) async {
    if (_config == null) {
      throw Exception('SocketService не инициализирован. Вызовите initialize() сначала.');
    }
    
    if (_socket?.connected == true) {
      _log('Сокет уже подключен');
      return;
    }
    
    _updateState(_currentState.copyWith(
      connectionState: SocketConnectionState.connecting,
    ));
    
    try {
      _log('Подключение к серверу...');
      
      // Создаем сокет с конфигурацией
      _socket = io.io(_config!.serverUrl, 
        io.OptionBuilder()
          .setTransports(_config!.transports)
          .setTimeout(_config!.connectionTimeout)
          .setReconnectionDelay(_config!.reconnectionDelay)
          .setExtraHeaders(_config!.extraHeaders)
          .setQuery({
            ..._config!.query,
            if (token != null) 'token': token,
          })
          .enableAutoConnect()
          .build()
      );
      
      _setupEventListeners();
      
      // Подключаемся
      _socket!.connect();
      
    } catch (e) {
      _log('Ошибка подключения: $e');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.error,
        error: e.toString(),
      ));
      rethrow;
    }
  }
  
  /// Отключение от сервера
  Future<void> disconnect() async {
    _log('Отключение от сервера...');
    
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    
    _updateState(_currentState.copyWith(
      connectionState: SocketConnectionState.disconnected,
      isAuthenticated: false,
      lastDisconnected: DateTime.now(),
    ));
  }
  
  /// Аутентификация пользователя
  Future<void> authenticate(String token, {String? userId}) async {
    if (!isConnected) {
      throw Exception('Сокет не подключен');
    }
    
    _log('Аутентификация пользователя...');
    
    final completer = Completer<void>();
    
    // Слушаем ответ на аутентификацию
    _socket!.once(SocketEvents.authenticated, (data) {
      _log('Аутентификация успешна: $data');
      _updateState(_currentState.copyWith(
        isAuthenticated: true,
        userId: userId ?? data['userId'],
      ));
      completer.complete();
    });
    
    _socket!.once(SocketEvents.authError, (data) {
      _log('Ошибка аутентификации: $data');
      _updateState(_currentState.copyWith(
        isAuthenticated: false,
        error: data['message'] ?? 'Ошибка аутентификации',
      ));
      completer.completeError(Exception(data['message'] ?? 'Ошибка аутентификации'));
    });
    
    // Отправляем токен для аутентификации
    _socket!.emit(SocketEvents.authenticate, {'token': token});
    
    return completer.future;
  }
  
  /// Отправка сообщения
  void emit(String event, [dynamic data]) {
    if (!isConnected) {
      _log('Попытка отправить событие "$event" при отключенном сокете');
      return;
    }
    
    _log('Отправка события: $event, данные: $data');
    _socket!.emit(event, data);
  }
  
  /// Отправка сообщения с подтверждением
  Future<dynamic> emitWithAck(String event, [dynamic data]) async {
    if (!isConnected) {
      throw Exception('Сокет не подключен');
    }
    
    _log('Отправка события с подтверждением: $event, данные: $data');
    
    final completer = Completer<dynamic>();
    
    _socket!.emitWithAck(event, data, ack: (response) {
      _log('Получен ответ на $event: $response');
      completer.complete(response);
    });
    
    return completer.future;
  }
  
  /// Подписка на событие
  void on(String event, Function(dynamic) callback) {
    _socket?.on(event, callback);
  }
  
  /// Одноразовая подписка на событие
  void once(String event, Function(dynamic) callback) {
    _socket?.once(event, callback);
  }
  
  /// Отписка от события
  void off(String event, [Function(dynamic)? callback]) {
    _socket?.off(event, callback);
  }
  
  /// Присоединение к комнате
  Future<void> joinRoom(String roomId) async {
    if (!canSendMessages) {
      throw Exception('Невозможно присоединиться к комнате: сокет не подключен или не аутентифицирован');
    }
    
    _log('Присоединение к комнате: $roomId');
    emit(SocketEvents.joinChat, {'roomId': roomId});
  }
  
  /// Покидание комнаты
  Future<void> leaveRoom(String roomId) async {
    if (!isConnected) {
      return;
    }
    
    _log('Покидание комнаты: $roomId');
    emit(SocketEvents.leaveChat, {'roomId': roomId});
  }
  
  /// Отправка сообщения в чат
  Future<void> sendMessage({
    required String chatId,
    required String message,
    String? messageType,
    Map<String, dynamic>? metadata,
  }) async {
    if (!canSendMessages) {
      throw Exception('Невозможно отправить сообщение: сокет не подключен или не аутентифицирован');
    }
    
    final messageData = {
      'chatId': chatId,
      'message': message,
      'type': messageType ?? 'text',
      'timestamp': DateTime.now().toIso8601String(),
      if (metadata != null) 'metadata': metadata,
    };
    
    _log('Отправка сообщения: $messageData');
    emit(SocketEvents.sendMessage, messageData);
  }
  
  /// Отправка индикатора печати
  void sendTyping(String chatId, bool isTyping) {
    if (!canSendMessages) return;
    
    emit(isTyping ? SocketEvents.typing : SocketEvents.stopTyping, {
      'chatId': chatId,
    });
  }
  
  /// Настройка слушателей событий
  void _setupEventListeners() {
    if (_socket == null) return;
    
    // Подключение
    _socket!.onConnect((_) {
      _log('Подключен к серверу');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.connected,
        lastConnected: DateTime.now(),
        reconnectAttempts: 0,
        error: null,
      ));
      
      _eventController.add(SocketEvent(SocketEvents.connect, null));
    });
    
    // Отключение
    _socket!.onDisconnect((reason) {
      _log('Отключен от сервера: $reason');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.disconnected,
        isAuthenticated: false,
        lastDisconnected: DateTime.now(),
      ));
      
      _eventController.add(SocketEvent(SocketEvents.disconnect, reason));
    });
    
    // Ошибка подключения
    _socket!.onConnectError((error) {
      _log('Ошибка подключения: $error');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.error,
        error: error.toString(),
      ));
      
      _eventController.add(SocketEvent(SocketEvents.connectError, error));
    });
    
    // Переподключение
    _socket!.on(SocketEvents.reconnect, (attempt) {
      _log('Переподключение, попытка: $attempt');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.reconnecting,
        reconnectAttempts: attempt,
      ));
      
      _eventController.add(SocketEvent(SocketEvents.reconnect, attempt));
    });
    
    // Ошибка переподключения
    _socket!.on(SocketEvents.reconnectError, (error) {
      _log('Ошибка переподключения: $error');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.error,
        error: error.toString(),
      ));
      
      _eventController.add(SocketEvent(SocketEvents.reconnectError, error));
    });
    
    // Новое сообщение
    _socket!.on(SocketEvents.newMessage, (data) {
      _log('Новое сообщение: $data');
      _messageController.add(Map<String, dynamic>.from(data));
      _eventController.add(SocketEvent(SocketEvents.newMessage, data));
    });
    
    // Пинг-понг для поддержания соединения
    _socket!.on(SocketEvents.ping, (_) {
      emit(SocketEvents.pong);
    });
    
    // Общий обработчик ошибок
    _socket!.on(SocketEvents.error, (error) {
      _log('Ошибка сокета: $error');
      _updateState(_currentState.copyWith(error: error.toString()));
      _eventController.add(SocketEvent(SocketEvents.error, error));
    });
  }
  
  /// Обновление состояния
  void _updateState(SocketState newState) {
    _currentState = newState;
    _stateController.add(newState);
  }
  
  /// Логирование
  void _log(String message) {
    if (_config?.enableLogging == true || kDebugMode) {
      _logger.info('[SocketService] $message');
    }
  }
  
  /// Освобождение ресурсов
  void dispose() {
    _log('Освобождение ресурсов SocketService');
    
    disconnect();
    
    _stateController.close();
    _messageController.close();
    _eventController.close();
    
    _instance = null;
  }
}

/// Класс для событий сокета
class SocketEvent {
  final String name;
  final dynamic data;
  final DateTime timestamp;
  
  SocketEvent(this.name, this.data) : timestamp = DateTime.now();
  
  @override
  String toString() => 'SocketEvent(name: $name, data: $data, timestamp: $timestamp)';
}