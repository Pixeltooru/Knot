import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:talker/talker.dart';

import 'socket_config.dart';
import 'socket_events.dart';
import 'socket_state.dart';

/// MHP2 совместимый Socket.IO сервис для KNOT
class MHP2SocketService {
  static MHP2SocketService? _instance;
  static MHP2SocketService get instance => _instance ??= MHP2SocketService._();
  
  MHP2SocketService._();
  
  io.Socket? _socket;
  SocketConfig? _config;
  final Talker _logger = Talker();
  
  /// Состояние аутентификации
  bool isAuthenticated = false;
  bool authInProgress = false;
  String? currentUserId;
  String? jwtToken;
  
  /// Контроллеры для стримов
  final StreamController<SocketState> _stateController = 
      StreamController<SocketState>.broadcast();
  final StreamController<Map<String, dynamic>> _messageController = 
      StreamController<Map<String, dynamic>>.broadcast();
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
  bool get canSendMessages => _currentState.canSendMessages;
  
  /// Инициализация сервиса с MHP2 конфигурацией
  Future<void> initialize(SocketConfig config) async {
    _config = config;
    _log('Инициализация MHP2 Socket.IO сервиса');
    _log('Server URL: ${config.serverUrl}');
    _log('Device ID: ${config.deviceId}');
    _log('User Agent: ${config.userAgent}');
    
    if (config.autoConnect) {
      await connect();
    }
  }
  
  /// Подключение к серверу с MHP2 параметрами
  Future<void> connect({String? token}) async {
    if (_config == null) {
      throw Exception('MHP2SocketService не инициализирован. Вызовите initialize() сначала.');
    }
    
    if (_socket?.connected == true) {
      _log('Сокет уже подключен');
      return;
    }
    
    if (token != null) {
      jwtToken = token;
    }
    
    _updateState(_currentState.copyWith(
      connectionState: SocketConnectionState.connecting,
    ));
    
    try {
      _log('Подключение к MHP2 серверу...');
      
      // Создаем сокет с MHP2 конфигурацией
      _socket = io.io(_config!.serverUrl, 
        io.OptionBuilder()
          .setTransports(_config!.transports) // polling → websocket эскалация
          .setTimeout(_config!.connectionTimeout)
          .setReconnectionDelay(_config!.reconnectionDelay)
          .setReconnectionDelayMax(_config!.reconnectionDelayMax)
          .setRandomizationFactor(_config!.randomizationFactor)
          .setExtraHeaders(_config!.extraHeaders)
          .setQuery(_config!.query)
          .enableAutoConnect()
          .enableReconnection()
          .build()
      );
      
      _setupMHP2EventListeners();
      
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
  
  /// Настройка слушателей событий MHP2
  void _setupMHP2EventListeners() {
    if (_socket == null) return;
    
    // === ПОДКЛЮЧЕНИЕ ===
    _socket!.onConnect((_) {
      _log('Подключен к MHP2 серверу');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.connected,
        lastConnected: DateTime.now(),
        reconnectAttempts: 0,
        error: null,
      ));
      
      // Сбрасываем состояние аутентификации при переподключении
      isAuthenticated = false;
      authInProgress = false;
      
      _eventController.add(SocketEvent(SocketEvents.connect, null));
    });
    
    _socket!.onDisconnect((reason) {
      _log('Отключен от MHP2 сервера: $reason');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.disconnected,
        isAuthenticated: false,
        lastDisconnected: DateTime.now(),
      ));
      
      isAuthenticated = false;
      authInProgress = false;
      
      _eventController.add(SocketEvent(SocketEvents.disconnect, reason));
    });
    
    _socket!.onConnectError((error) {
      _log('Ошибка подключения к MHP2: $error');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.error,
        error: error.toString(),
      ));
      
      _eventController.add(SocketEvent(SocketEvents.connectError, error));
    });
    
    // === MHP2 АУТЕНТИФИКАЦИЯ ===
    _socket!.on(SocketEvents.authRequired, (data) {
      _log('MHP2: Требуется аутентификация: $data');
      
      // Отправляем authenticate только если еще не аутентифицированы
      if (!isAuthenticated && !authInProgress) {
        authInProgress = true;
        _authenticateMHP2();
      }
      
      _eventController.add(SocketEvent(SocketEvents.authRequired, data));
    });
    
    _socket!.on(SocketEvents.authSuccess, (data) {
      _log('MHP2: Аутентификация успешна: $data');
      
      isAuthenticated = true;
      authInProgress = false;
      currentUserId = data['user_id']?.toString();
      
      _updateState(_currentState.copyWith(
        isAuthenticated: true,
        userId: currentUserId,
      ));
      
      // Отправляем готовность клиента
      _socket!.emit(SocketEvents.clientReady, {'ready': true});
      
      _eventController.add(SocketEvent(SocketEvents.authSuccess, data));
    });
    
    _socket!.on(SocketEvents.authFailed, (data) {
      _log('MHP2: Ошибка аутентификации: $data');
      
      isAuthenticated = false;
      authInProgress = false;
      
      _updateState(_currentState.copyWith(
        isAuthenticated: false,
        error: data['message'] ?? 'Ошибка аутентификации',
      ));
      
      _eventController.add(SocketEvent(SocketEvents.authFailed, data));
    });
    
    _socket!.on(SocketEvents.authInProgress, (data) {
      _log('MHP2: Аутентификация в процессе: $data');
      _eventController.add(SocketEvent(SocketEvents.authInProgress, data));
    });
    
    _socket!.on(SocketEvents.authTimeout, (data) {
      _log('MHP2: Таймаут аутентификации: $data');
      
      isAuthenticated = false;
      authInProgress = false;
      
      _updateState(_currentState.copyWith(
        isAuthenticated: false,
        error: 'Таймаут аутентификации',
      ));
      
      _eventController.add(SocketEvent(SocketEvents.authTimeout, data));
    });
    
    _socket!.on(SocketEvents.sessionReplaced, (data) {
      _log('MHP2: Сессия заменена: $data');
      
      isAuthenticated = false;
      authInProgress = false;
      
      _updateState(_currentState.copyWith(
        isAuthenticated: false,
        error: 'Сессия заменена с другого устройства',
      ));
      
      _eventController.add(SocketEvent(SocketEvents.sessionReplaced, data));
    });
    
    // === MHP2 СООБЩЕНИЯ ===
    _socket!.on(SocketEvents.messageDelivery, (data) {
      _log('MHP2: Получено сообщение: $data');
      _messageController.add(Map<String, dynamic>.from(data));
      _eventController.add(SocketEvent(SocketEvents.messageDelivery, data));
    });
    
    _socket!.on(SocketEvents.messageReady, (data) {
      _log('MHP2: Сообщение готово: $data');
      _eventController.add(SocketEvent(SocketEvents.messageReady, data));
    });
    
    _socket!.on(SocketEvents.messageAck, (data) {
      _log('MHP2: Подтверждение сообщения: $data');
      _eventController.add(SocketEvent(SocketEvents.messageAck, data));
    });
    
    _socket!.on(SocketEvents.messageError, (data) {
      _log('MHP2: Ошибка сообщения: $data');
      _eventController.add(SocketEvent(SocketEvents.messageError, data));
    });
    
    // === FCM ТОКЕНЫ ===
    _socket!.on(SocketEvents.fcmTokenRegistered, (data) {
      _log('MHP2: FCM токен зарегистрирован: $data');
      _eventController.add(SocketEvent(SocketEvents.fcmTokenRegistered, data));
    });
    
    _socket!.on(SocketEvents.fcmTokenError, (data) {
      _log('MHP2: Ошибка FCM токена: $data');
      _eventController.add(SocketEvent(SocketEvents.fcmTokenError, data));
    });
    
    // === ПЕРЕПОДКЛЮЧЕНИЕ ===
    _socket!.on(SocketEvents.reconnect, (attempt) {
      _log('MHP2: Переподключение, попытка: $attempt');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.reconnecting,
        reconnectAttempts: attempt,
      ));
      
      _eventController.add(SocketEvent(SocketEvents.reconnect, attempt));
    });
    
    _socket!.on(SocketEvents.reconnectError, (error) {
      _log('MHP2: Ошибка переподключения: $error');
      _updateState(_currentState.copyWith(
        connectionState: SocketConnectionState.error,
        error: error.toString(),
      ));
      
      _eventController.add(SocketEvent(SocketEvents.reconnectError, error));
    });
    
    // === ОБЩИЕ ОШИБКИ ===
    _socket!.on(SocketEvents.error, (error) {
      _log('MHP2: Ошибка сокета: $error');
      _handleMHP2Error(error);
      _eventController.add(SocketEvent(SocketEvents.error, error));
    });
  }
  
  /// MHP2 аутентификация
  void _authenticateMHP2() {
    if (jwtToken == null || _config == null) {
      _log('MHP2: Нет JWT токена или конфигурации для аутентификации');
      return;
    }
    
    _log('MHP2: Отправка аутентификации...');
    
    _socket!.emit(SocketEvents.authenticate, {
      'token': jwtToken,
      'user_agent': _config!.userAgent,
      'device_id': _config!.deviceId,
    });
  }
  
  /// Обработка ошибок MHP2
  void _handleMHP2Error(dynamic error) {
    if (error is Map) {
      final statusCode = error['status'];
      final message = error['message'];
      
      switch (statusCode) {
        case 401:
          _log('MHP2: Токен истек - требуется обновление');
          _updateState(_currentState.copyWith(error: 'Токен истек'));
          break;
        case 403:
          _log('MHP2: Аккаунт заблокирован');
          _updateState(_currentState.copyWith(error: 'Аккаунт заблокирован'));
          break;
        case 429:
          _log('MHP2: Превышен лимит запросов');
          _updateState(_currentState.copyWith(error: 'Превышен лимит запросов'));
          break;
        default:
          _log('MHP2: Общая ошибка: $statusCode - $message');
          _updateState(_currentState.copyWith(error: message?.toString()));
      }
    }
  }
  
  /// MHP2 Two-Phase Commit: Фаза 1 - Подготовка сообщения
  Future<String?> prepareMessage({
    String? recipientUniqueId,
    int? chatId,
    required int contentSize,
    String messageType = 'text',
    int priority = 0,
    Map<String, dynamic>? metadata,
    List<Map<String, dynamic>>? attachments,
  }) async {
    if (!canSendMessages) {
      throw Exception('Невозможно подготовить сообщение: не подключен или не аутентифицирован');
    }
    
    final completer = Completer<String?>();
    
    final prepareData = {
      'type': 'message_prepare',
      'to': recipientUniqueId,
      'chat_id': chatId,
      'content_size': contentSize,
      'message_type': messageType,
      'priority': priority,
      'session_tag': _config!.deviceId,
      'metadata': metadata ?? {'device': 'mobile'},
      if (attachments != null) 'attachments': attachments,
    };
    
    _log('MHP2: Подготовка сообщения: $prepareData');
    
    // Слушаем ответ message_ready
    _socket!.once(SocketEvents.messageReady, (data) {
      if (data['ready'] == true) {
        completer.complete(data['message_id']);
      } else {
        completer.complete(null);
      }
    });
    
    _socket!.emit(SocketEvents.messagePrepare, prepareData);
    
    return completer.future;
  }
  
  /// MHP2 Two-Phase Commit: Фаза 2 - Отправка содержимого
  Future<bool> sendMessage({
    required String messageId,
    required String encryptedPayload,
    bool isBackground = false,
  }) async {
    if (!canSendMessages) {
      throw Exception('Невозможно отправить сообщение: не подключен или не аутентифицирован');
    }
    
    final completer = Completer<bool>();
    
    final sendData = {
      'type': 'message_send',
      'message_id': messageId,
      'payload': {
        'ciphertext': encryptedPayload,
      },
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'is_background': isBackground,
      'from_cm': false,
    };
    
    _log('MHP2: Отправка сообщения: $messageId');
    
    // Слушаем подтверждение message_ack
    _socket!.once(SocketEvents.messageAck, (data) {
      completer.complete(data['status'] == 'accepted');
    });
    
    _socket!.emit(SocketEvents.messageSend, sendData);
    
    return completer.future;
  }
  
  /// MHP2 полная отправка сообщения (две фазы)
  Future<bool> sendCompleteMessage({
    String? recipientUniqueId,
    int? chatId,
    required String messageContent,
    String messageType = 'text',
    List<Map<String, dynamic>>? attachments,
  }) async {
    try {
      // Шифруем содержимое (заглушка - в реальности использовать E2E шифрование)
      final encryptedContent = _encryptMessage(messageContent);
      final contentSize = encryptedContent.length;
      
      // Фаза 1: Подготовка
      final messageId = await prepareMessage(
        recipientUniqueId: recipientUniqueId,
        chatId: chatId,
        contentSize: contentSize,
        messageType: messageType,
        attachments: attachments,
      );
      
      if (messageId == null) {
        _log('MHP2: Не удалось подготовить сообщение');
        return false;
      }
      
      // Фаза 2: Отправка
      final success = await sendMessage(
        messageId: messageId,
        encryptedPayload: encryptedContent,
      );
      
      return success;
    } catch (e) {
      _log('MHP2: Ошибка отправки сообщения: $e');
      return false;
    }
  }
  
  /// Присоединение к чату
  Future<void> joinChat(int chatId) async {
    if (!canSendMessages) {
      throw Exception('Невозможно присоединиться к чату: не подключен или не аутентифицирован');
    }
    
    _log('MHP2: Присоединение к чату: $chatId');
    _socket!.emit(SocketEvents.joinChat, {'chat_id': chatId});
  }
  
  /// Покидание чата
  Future<void> leaveChat(int chatId) async {
    if (!isConnected) return;
    
    _log('MHP2: Покидание чата: $chatId');
    _socket!.emit(SocketEvents.leaveChat, {'chat_id': chatId});
  }
  
  /// Присоединение к DM
  Future<void> joinDM(String uniqueId) async {
    if (!canSendMessages) {
      throw Exception('Невозможно присоединиться к DM: не подключен или не аутентифицирован');
    }
    
    _log('MHP2: Присоединение к DM: $uniqueId');
    _socket!.emit(SocketEvents.joinDm, {'unique_id': uniqueId});
  }
  
  /// Покидание DM
  Future<void> leaveDM(String uniqueId) async {
    if (!isConnected) return;
    
    _log('MHP2: Покидание DM: $uniqueId');
    _socket!.emit(SocketEvents.leaveDm, {'unique_id': uniqueId});
  }
  
  /// Регистрация FCM токена
  void registerFCMToken(String fcmToken) {
    if (!canSendMessages) {
      _log('MHP2: Невозможно зарегистрировать FCM токен: не подключен');
      return;
    }
    
    _log('MHP2: Регистрация FCM токена');
    _socket!.emit(SocketEvents.registerFcmToken, {
      'fcm_token': fcmToken,
      'device_id': _config!.deviceId,
    });
  }
  
  /// Обновление статуса пользователя
  void updateUserStatus(String status) {
    if (!canSendMessages) return;
    
    _log('MHP2: Обновление статуса: $status');
    _socket!.emit(SocketEvents.userStatus, {
      'status': status,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }
  
  /// Отправка индикатора печати
  void sendTypingIndicator(String chatId, bool isTyping) {
    if (!canSendMessages) return;
    
    _socket!.emit(SocketEvents.typing, {
      'chat_id': chatId,
      'is_typing': isTyping,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }
  
  /// Отправка произвольного события
  void emit(String event, [dynamic data]) {
    if (!isConnected) {
      _log('MHP2: Попытка отправить событие "$event" при отключенном сокете');
      return;
    }
    
    _log('MHP2: Отправка события: $event, данные: $data');
    _socket!.emit(event, data);
  }
  
  /// Получение конфигурации
  SocketConfig? get config => _config;
  
  /// Отключение от сервера
  Future<void> disconnect() async {
    _log('MHP2: Отключение от сервера...');
    
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    
    isAuthenticated = false;
    authInProgress = false;
    currentUserId = null;
    
    _updateState(_currentState.copyWith(
      connectionState: SocketConnectionState.disconnected,
      isAuthenticated: false,
      lastDisconnected: DateTime.now(),
    ));
  }
  
  /// Простое шифрование (заглушка)
  String _encryptMessage(String plaintext) {
    // В реальном приложении использовать E2E шифрование
    return plaintext; // Заглушка
  }
  
  /// Обновление состояния
  void _updateState(SocketState newState) {
    _currentState = newState;
    _stateController.add(newState);
  }
  
  /// Логирование
  void _log(String message) {
    if (_config?.enableLogging == true || kDebugMode) {
      _logger.info('[MHP2SocketService] $message');
    }
  }
  
  /// Освобождение ресурсов
  void dispose() {
    _log('MHP2: Освобождение ресурсов');
    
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