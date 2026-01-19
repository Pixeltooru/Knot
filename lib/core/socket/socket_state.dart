/// Состояния Socket.IO подключения
enum SocketConnectionState {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error,
}

/// Статусы подключения (для UI)
enum ConnectionStatus {
  connected,
  connecting,
  reconnecting,
  disconnected,
  error,
}

/// Состояние Socket.IO сервиса
class SocketState {
  final SocketConnectionState connectionState;
  final bool isAuthenticated;
  final int reconnectAttempts;
  final int maxReconnectAttempts;
  final String? error;
  final String? userId;
  final DateTime? lastConnected;
  final DateTime? lastDisconnected;
  final Map<String, dynamic> metadata;
  
  const SocketState({
    this.connectionState = SocketConnectionState.disconnected,
    this.isAuthenticated = false,
    this.reconnectAttempts = 0,
    this.maxReconnectAttempts = 5,
    this.error,
    this.userId,
    this.lastConnected,
    this.lastDisconnected,
    this.metadata = const {},
  });
  
  /// Проверяет, подключен ли сокет
  bool get isConnected => connectionState == SocketConnectionState.connected;
  
  /// Проверяет, подключается ли сокет
  bool get isConnecting => connectionState == SocketConnectionState.connecting;
  
  /// Проверяет, можно ли отправлять сообщения
  bool get canSendMessages => isConnected && isAuthenticated;
  
  /// Проверяет, нужно ли переподключаться
  bool get shouldReconnect => 
      connectionState == SocketConnectionState.error && 
      reconnectAttempts < maxReconnectAttempts;
  
  /// Преобразует в ConnectionStatus для UI
  ConnectionStatus get status {
    switch (connectionState) {
      case SocketConnectionState.connected:
        return ConnectionStatus.connected;
      case SocketConnectionState.connecting:
        return ConnectionStatus.connecting;
      case SocketConnectionState.reconnecting:
        return ConnectionStatus.reconnecting;
      case SocketConnectionState.error:
        return ConnectionStatus.error;
      case SocketConnectionState.disconnected:
        return ConnectionStatus.disconnected;
    }
  }
      
  /// Копирует состояние с изменениями
  SocketState copyWith({
    SocketConnectionState? connectionState,
    bool? isAuthenticated,
    int? reconnectAttempts,
    int? maxReconnectAttempts,
    String? error,
    String? userId,
    DateTime? lastConnected,
    DateTime? lastDisconnected,
    Map<String, dynamic>? metadata,
  }) {
    return SocketState(
      connectionState: connectionState ?? this.connectionState,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      reconnectAttempts: reconnectAttempts ?? this.reconnectAttempts,
      maxReconnectAttempts: maxReconnectAttempts ?? this.maxReconnectAttempts,
      error: error ?? this.error,
      userId: userId ?? this.userId,
      lastConnected: lastConnected ?? this.lastConnected,
      lastDisconnected: lastDisconnected ?? this.lastDisconnected,
      metadata: metadata ?? this.metadata,
    );
  }
}