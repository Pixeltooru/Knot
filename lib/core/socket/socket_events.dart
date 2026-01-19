/// Socket.IO события для приложения KNOT (MHP2 Protocol v2.4)
class SocketEvents {
  // === ПОДКЛЮЧЕНИЕ ===
  static const String connect = 'connect';
  static const String disconnect = 'disconnect';
  static const String connectError = 'connect_error';
  static const String reconnect = 'reconnect';
  static const String reconnectError = 'reconnect_error';
  static const String reconnectFailed = 'reconnect_failed';
  
  // === АУТЕНТИФИКАЦИЯ (MHP2) ===
  static const String authenticate = 'authenticate';
  static const String authRequired = 'auth_required';
  static const String authSuccess = 'auth_success';
  static const String authFailed = 'auth_failed';
  static const String authInProgress = 'auth_in_progress';
  static const String authTimeout = 'auth_timeout';
  static const String sessionReplaced = 'session_replaced';
  static const String clientReady = 'client_ready';
  static const String authenticated = 'authenticated';
  static const String authError = 'auth_error';
  
  // === MHP2 ПРОТОКОЛ СООБЩЕНИЙ (Two-Phase Commit) ===
  // Фаза 1: Подготовка
  static const String messagePrepare = 'message_prepare';
  static const String messageReady = 'message_ready';
  
  // Фаза 2: Отправка
  static const String messageSend = 'message_send';
  static const String messageAck = 'message_ack';
  
  // Фаза 3: Доставка
  static const String messageDelivery = 'message_delivery';
  static const String messageError = 'message_error';
  
  // === УПРАВЛЕНИЕ СООБЩЕНИЯМИ ===
  static const String messageEdit = 'message_edit';
  static const String messageEditAck = 'message_edit_ack';
  static const String messageDelete = 'message_delete';
  static const String messageDeleteAck = 'message_delete_ack';
  static const String messageReact = 'message_react';
  static const String messageReactAck = 'message_react_ack';
  static const String messagePin = 'message_pin';
  static const String messagePinAck = 'message_pin_ack';
  static const String newMessage = 'new_message';
  static const String sendMessage = 'send_message';
  
  // === КОМНАТЫ И ЧАТЫ ===
  static const String joinChat = 'join_chat';
  static const String leaveChat = 'leave_chat';
  static const String joinDm = 'join_dm';
  static const String leaveDm = 'leave_dm';
  
  // === СТАТУСЫ И ПРИСУТСТВИЕ ===
  static const String userStatus = 'user_status';
  static const String statusUpdate = 'status_update';
  static const String typing = 'typing';
  static const String stopTyping = 'stop_typing';
  static const String userOnline = 'user_online';
  static const String userOffline = 'user_offline';
  static const String userTyping = 'user_typing';
  static const String userStoppedTyping = 'user_stopped_typing';
  
  // === FCM PUSH УВЕДОМЛЕНИЯ ===
  static const String registerFcmToken = 'register_fcm_token';
  static const String fcmTokenRegistered = 'fcm_token_registered';
  static const String fcmTokenError = 'fcm_token_error';
  static const String notification = 'notification';
  
  // === HANDSHAKE ПРОТОКОЛ ===
  static const String handshakeInit = 'handshake_init';
  static const String handshakeRequest = 'handshake_request';
  static const String handshakeResponse = 'handshake_response';
  static const String handshakeComplete = 'handshake_complete';
  
  // === СИСТЕМНЫЕ ===
  static const String ping = 'ping';
  static const String pong = 'pong';
  static const String error = 'error';
  static const String serverMessage = 'server_message';
  
  // === ЗВОНКИ (WebRTC) ===
  static const String callInitiate = 'call_initiate';
  static const String callAnswer = 'call_answer';
  static const String callReject = 'call_reject';
  static const String callEnd = 'call_end';
  static const String callOffer = 'call_offer';
  static const String callIceCandidate = 'call_ice_candidate';
}