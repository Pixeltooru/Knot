import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:talker/talker.dart';

import 'mhp2_socket_service.dart';
import 'mhp2_message_data.dart';
import 'mhp2_validation.dart';
import 'socket_config.dart';
import 'socket_events.dart';
import 'socket_state.dart';

/// Полный менеджер для MHP2 протокола
class MHP2Manager {
  static MHP2Manager? _instance;
  static MHP2Manager get instance => _instance ??= MHP2Manager._();
  
  MHP2Manager._();
  
  final MHP2SocketService _socketService = MHP2SocketService.instance;
  final Talker _logger = Talker();
  
  /// Callbacks для событий
  Function(Map<String, dynamic>)? onAuthenticated;
  Function(Map<String, dynamic>)? onAuthError;
  Function(Map<String, dynamic>)? onAuthTimeout;
  Function(Map<String, dynamic>)? onSessionReplaced;
  Function(MHP2MessageData)? onMessageReceived;
  Function(String, String, String)? onMessageError;
  Function()? onTokenExpired;
  Function()? onAccountBlocked;
  Function()? onRateLimitExceeded;
  Function()? onReconnectionFailed;
  Function(String, String)? onHandshakeRequest;
  Function(String, String)? onHandshakeComplete;
  
  /// Активные чаты и DM
  final Set<int> _activeChats = {};
  final Set<String> _activeDMs = {};
  
  /// Инициализация MHP2 менеджера
  Future<void> initialize({
    required String serverUrl,
    required String deviceId,
    String? jwtToken,
    String userAgent = 'MVP/6.9.6 (flutter; mobile)',
  }) async {
    _log('Инициализация MHP2 менеджера');
    
    // Валидируем конфигурацию
    final validation = MHP2Validation.validateSocketConfig(
      serverUrl: serverUrl,
      deviceId: deviceId,
      userAgent: userAgent,
      jwtToken: jwtToken,
    );
    
    if (!validation.isValid) {
      throw Exception('Некорректная конфигурация: ${validation.errorsAsString}');
    }
    
    // Создаем конфигурацию
    final config = SocketConfig(
      serverUrl: serverUrl,
      deviceId: deviceId,
      userAgent: userAgent,
      enableLogging: kDebugMode,
      transports: ['polling', 'websocket'], // MHP2 эскалация
    );
    
    // Инициализируем сервис
    await _socketService.initialize(config);
    
    // Настраиваем обработчики событий
    _setupEventHandlers();
    
    _log('MHP2 менеджер инициализирован');
  }
  
  /// Подключение и аутентификация
  Future<void> connectAndAuthenticate({
    required String jwtToken,
    String? userId,
  }) async {
    try {
      _log('MHP2: Подключение и аутентификация...');
      
      // Подключаемся к серверу
      await _socketService.connect(token: jwtToken);
      
      // Ждем подключения (аутентификация произойдет автоматически через auth_required)
      await _waitForAuthentication();
      
      _log('MHP2: Подключение и аутентификация успешны');
      
    } catch (e) {
      _log('MHP2: Ошибка подключения и аутентификации: $e');
      rethrow;
    }
  }
  
  /// Ожидание аутентификации
  Future<void> _waitForAuthentication({Duration timeout = const Duration(seconds: 30)}) async {
    final completer = Completer<void>();
    late StreamSubscription subscription;
    
    subscription = _socketService.stateStream.listen((state) {
      if (state.isAuthenticated) {
        subscription.cancel();
        completer.complete();
      } else if (state.connectionState == SocketConnectionState.error) {
        subscription.cancel();
        completer.completeError(Exception(state.error ?? 'Ошибка аутентификации'));
      }
    });
    
    // Таймаут
    Timer(timeout, () {
      if (!completer.isCompleted) {
        subscription.cancel();
        completer.completeError(TimeoutException('Таймаут аутентификации', timeout));
      }
    });
    
    return completer.future;
  }
  
  /// Настройка обработчиков событий
  void _setupEventHandlers() {
    // Аутентификация
    _socketService.eventStream.listen((event) {
      switch (event.name) {
        case SocketEvents.authSuccess:
          _log('MHP2: Аутентификация успешна');
          onAuthenticated?.call(event.data);
          
          // Регистрируем FCM токен и присоединяемся к активным чатам
          _postAuthenticationSetup();
          break;
          
        case SocketEvents.authFailed:
          _log('MHP2: Ошибка аутентификации');
          onAuthError?.call(event.data);
          break;
          
        case SocketEvents.authTimeout:
          _log('MHP2: Таймаут аутентификации');
          onAuthTimeout?.call(event.data);
          break;
          
        case SocketEvents.sessionReplaced:
          _log('MHP2: Сессия заменена');
          onSessionReplaced?.call(event.data);
          break;
          
        case SocketEvents.messageDelivery:
          _handleMessageDelivery(event.data);
          break;
          
        case SocketEvents.messageError:
          _handleMessageError(event.data);
          break;
          
        case SocketEvents.error:
          _handleSocketError(event.data);
          break;
          
        case SocketEvents.reconnectFailed:
          _log('MHP2: Переподключение не удалось');
          onReconnectionFailed?.call();
          break;
          
        case SocketEvents.handshakeRequest:
          _handleHandshakeRequest(event.data);
          break;
          
        case SocketEvents.handshakeComplete:
          _handleHandshakeComplete(event.data);
          break;
      }
    });
  }
  
  /// Действия после успешной аутентификации
  void _postAuthenticationSetup() {
    // Присоединяемся к активным чатам
    _joinActiveChats();
  }
  
  /// Присоединение к активным чатам
  void _joinActiveChats() {
    _log('MHP2: Присоединение к активным чатам');
    
    // Присоединяемся к групповым чатам
    for (final chatId in _activeChats) {
      _socketService.joinChat(chatId);
    }
    
    // Присоединяемся к DM
    for (final dmUniqueId in _activeDMs) {
      _socketService.joinDM(dmUniqueId);
    }
  }
  
  /// Обработка входящих сообщений
  void _handleMessageDelivery(Map<String, dynamic> data) {
    try {
      final messageData = MHP2MessageData.fromJson(data);
      _log('MHP2: Получено сообщение от ${messageData.from}');
      onMessageReceived?.call(messageData);
    } catch (e) {
      _log('MHP2: Ошибка парсинга сообщения: $e');
    }
  }
  
  /// Обработка ошибок сообщений
  void _handleMessageError(Map<String, dynamic> data) {
    final messageId = data['message_id'] ?? '';
    final error = data['error'] ?? 'Неизвестная ошибка';
    final details = data['details'] ?? '';
    
    _log('MHP2: Ошибка сообщения $messageId: $error');
    onMessageError?.call(messageId, error, details);
  }
  
  /// Обработка ошибок сокета
  void _handleSocketError(dynamic error) {
    if (error is Map) {
      final statusCode = error['status'];
      switch (statusCode) {
        case 401:
          _log('MHP2: Токен истек');
          onTokenExpired?.call();
          break;
        case 403:
          _log('MHP2: Аккаунт заблокирован');
          onAccountBlocked?.call();
          break;
        case 429:
          _log('MHP2: Превышен лимит запросов');
          onRateLimitExceeded?.call();
          break;
      }
    }
  }
  
  /// Обработка запроса handshake
  void _handleHandshakeRequest(Map<String, dynamic> data) {
    final handshakeId = data['handshake_id'] ?? '';
    final fromUserId = data['from'] ?? '';
    
    _log('MHP2: Запрос handshake от $fromUserId');
    onHandshakeRequest?.call(handshakeId, fromUserId);
  }
  
  /// Обработка завершения handshake
  void _handleHandshakeComplete(Map<String, dynamic> data) {
    final handshakeId = data['handshake_id'] ?? '';
    final status = data['status'] ?? '';
    
    _log('MHP2: Handshake завершен: $handshakeId - $status');
    onHandshakeComplete?.call(handshakeId, status);
  }
  
  /// Отправка сообщения с полной валидацией
  Future<bool> sendMessage({
    String? recipientUniqueId,
    int? chatId,
    required String messageContent,
    String messageType = 'text',
    int priority = 0,
    Map<String, dynamic>? metadata,
    List<Map<String, dynamic>>? attachments,
  }) async {
    // Валидируем сообщение
    final validation = MHP2Validation.validateMessage(
      recipientUniqueId: recipientUniqueId,
      chatId: chatId,
      content: messageContent,
      messageType: messageType,
      priority: priority,
      metadata: metadata,
      attachments: attachments,
    );
    
    if (!validation.isValid) {
      _log('MHP2: Ошибка валидации сообщения: ${validation.errorsAsString}');
      return false;
    }
    
    try {
      return await _socketService.sendCompleteMessage(
        recipientUniqueId: recipientUniqueId,
        chatId: chatId,
        messageContent: messageContent,
        messageType: messageType,
        attachments: attachments,
      );
    } catch (e) {
      _log('MHP2: Ошибка отправки сообщения: $e');
      return false;
    }
  }
  
  /// Присоединение к групповому чату
  Future<void> joinChat(int chatId) async {
    if (!MHP2Validation.isValidChatId(chatId)) {
      throw ArgumentError('Некорректный Chat ID: $chatId');
    }
    
    _activeChats.add(chatId);
    
    if (_socketService.canSendMessages) {
      await _socketService.joinChat(chatId);
    }
  }
  
  /// Покидание группового чата
  Future<void> leaveChat(int chatId) async {
    _activeChats.remove(chatId);
    
    if (_socketService.isConnected) {
      await _socketService.leaveChat(chatId);
    }
  }
  
  /// Присоединение к DM
  Future<void> joinDM(String uniqueId) async {
    if (!MHP2Validation.isValidUniqueId(uniqueId)) {
      throw ArgumentError('Некорректный Unique ID: $uniqueId');
    }
    
    _activeDMs.add(uniqueId);
    
    if (_socketService.canSendMessages) {
      await _socketService.joinDM(uniqueId);
    }
  }
  
  /// Покидание DM
  Future<void> leaveDM(String uniqueId) async {
    _activeDMs.remove(uniqueId);
    
    if (_socketService.isConnected) {
      await _socketService.leaveDM(uniqueId);
    }
  }
  
  /// Регистрация FCM токена
  void registerFCMToken(String fcmToken) {
    if (!MHP2Validation.isValidFCMToken(fcmToken)) {
      _log('MHP2: Некорректный FCM токен');
      return;
    }
    
    _socketService.registerFCMToken(fcmToken);
  }
  
  /// Обновление статуса пользователя
  void updateUserStatus(String status) {
    if (!MHP2Validation.isValidUserStatus(status)) {
      _log('MHP2: Некорректный статус: $status');
      return;
    }
    
    _socketService.updateUserStatus(status);
  }
  
  /// Отправка индикатора печати
  void sendTypingIndicator(String chatId, bool isTyping) {
    _socketService.sendTypingIndicator(chatId, isTyping);
  }
  
  /// Debounced индикатор печати
  Timer? _typingTimer;
  void onTextChanged(String text, String chatId) {
    _typingTimer?.cancel();
    
    if (text.isNotEmpty) {
      sendTypingIndicator(chatId, true);
      _typingTimer = Timer(const Duration(seconds: 3), () {
        sendTypingIndicator(chatId, false);
      });
    } else {
      sendTypingIndicator(chatId, false);
    }
  }
  
  /// Инициация handshake
  Future<String?> initiateHandshake({
    required String recipientUniqueId,
    String protocol = 'MLS',
    Map<String, dynamic>? metadata,
  }) async {
    if (!MHP2Validation.isValidUniqueId(recipientUniqueId)) {
      throw ArgumentError('Некорректный recipient unique ID');
    }
    
    if (!MHP2Validation.isValidHandshakeProtocol(protocol)) {
      throw ArgumentError('Некорректный протокол handshake: $protocol');
    }
    
    final completer = Completer<String?>();
    
    // Слушаем ответ
    late StreamSubscription subscription;
    subscription = _socketService.eventStream.listen((event) {
      if (event.name == SocketEvents.handshakeResponse) {
        subscription.cancel();
        final data = event.data as Map<String, dynamic>;
        if (data['accepted'] == true) {
          completer.complete(data['handshake_id']);
        } else {
          completer.complete(null);
        }
      }
    });
    
    // Отправляем запрос через публичный метод
    _socketService.emit(SocketEvents.handshakeInit, {
      'to': recipientUniqueId,
      'protocol': protocol,
      'metadata': metadata ?? {
        'device_id': _socketService.config?.deviceId,
        'app_version': '6.9.6',
        'platform': kIsWeb ? 'web' : Platform.operatingSystem,
      },
    });
    
    return completer.future;
  }
  
  /// Ответ на handshake
  void respondToHandshake(String handshakeId, bool accept, {String protocol = 'MLS'}) {
    _socketService.emit(SocketEvents.handshakeResponse, {
      'handshake_id': handshakeId,
      'accepted': accept,
      'protocol': protocol,
    });
  }
  
  /// Получение текущего состояния
  SocketState get currentState => _socketService.currentState;
  
  /// Проверки состояния
  bool get isConnected => _socketService.isConnected;
  bool get isAuthenticated => _socketService.isAuthenticated;
  bool get canSendMessages => _socketService.canSendMessages;
  
  /// Стримы
  Stream<SocketState> get stateStream => _socketService.stateStream;
  Stream<Map<String, dynamic>> get messageStream => _socketService.messageStream;
  Stream<SocketEvent> get eventStream => _socketService.eventStream;
  
  /// Отключение
  Future<void> disconnect() async {
    _log('MHP2: Отключение менеджера');
    
    _typingTimer?.cancel();
    _activeChats.clear();
    _activeDMs.clear();
    
    await _socketService.disconnect();
  }
  
  /// Логирование
  void _log(String message) {
    if (kDebugMode) {
      _logger.info('[MHP2Manager] $message');
    }
  }
  
  /// Освобождение ресурсов
  void dispose() {
    _log('MHP2: Освобождение ресурсов менеджера');
    
    disconnect();
    _instance = null;
  }
}