/// Конфигурация Socket.IO для MVP
library;

import '../constants/api_constants.dart';

/// Конфигурация Socket.IO
class SocketIOConfig {
  final String serverUrl;
  final String? authToken;
  final Map<String, String> headers;
  final Duration connectTimeout;
  final Duration pingTimeout;
  final Duration pingInterval;
  final List<String> transports;

  const SocketIOConfig({
    required this.serverUrl,
    this.authToken,
    this.headers = const {},
    this.connectTimeout = const Duration(seconds: 20),
    this.pingTimeout = const Duration(seconds: 60),
    this.pingInterval = const Duration(seconds: 25),
    this.transports = const ['polling', 'websocket'],
  });

  /// Создание копии с изменениями
  SocketIOConfig copyWith({
    String? serverUrl,
    String? authToken,
    Map<String, String>? headers,
    Duration? connectTimeout,
    Duration? pingTimeout,
    Duration? pingInterval,
    List<String>? transports,
  }) {
    return SocketIOConfig(
      serverUrl: serverUrl ?? this.serverUrl,
      authToken: authToken ?? this.authToken,
      headers: headers ?? this.headers,
      connectTimeout: connectTimeout ?? this.connectTimeout,
      pingTimeout: pingTimeout ?? this.pingTimeout,
      pingInterval: pingInterval ?? this.pingInterval,
      transports: transports ?? this.transports,
    );
  }

  /// Преобразование в Map
  Map<String, dynamic> toMap() {
    return {
      'serverUrl': serverUrl,
      'authToken': authToken,
      'headers': headers,
      'connectTimeout': connectTimeout.inMilliseconds,
      'pingTimeout': pingTimeout.inMilliseconds,
      'pingInterval': pingInterval.inMilliseconds,
      'transports': transports,
    };
  }

  @override
  String toString() {
    return 'SocketIOConfig(serverUrl: $serverUrl, transports: $transports)';
  }
}

/// Статическая конфигурация Socket.IO
class SocketIOConfiguration {
  /// Получение URL сервера Socket.IO
  static String getServerUrl() {
    return APIConstants.socketIOUrl;
  }

  /// Получение заголовков по умолчанию
  static Map<String, String> getHeaders() {
    return {
      'User-Agent': 'MVP-Flutter/1.0',
      'Accept': 'application/json',
    };
  }

  /// Получение таймаута подключения
  static Duration getConnectTimeout() {
    return const Duration(seconds: 20);
  }

  /// Получение таймаута ping
  static Duration getPingTimeout() {
    return const Duration(seconds: 60);
  }

  /// Получение интервала ping
  static Duration getPingInterval() {
    return const Duration(seconds: 25);
  }

  /// Получение поддерживаемых транспортов (Long Polling первым)
  static List<String> getTransports() {
    return ['polling', 'websocket'];
  }

  /// Создание конфигурации по умолчанию
  static SocketIOConfig createDefault({String? authToken}) {
    return SocketIOConfig(
      serverUrl: getServerUrl(),
      authToken: authToken,
      headers: getHeaders(),
      connectTimeout: getConnectTimeout(),
      pingTimeout: getPingTimeout(),
      pingInterval: getPingInterval(),
      transports: getTransports(),
    );
  }

  /// Создание конфигурации только для WebSocket
  static SocketIOConfig createWebSocketOnly({String? authToken}) {
    return SocketIOConfig(
      serverUrl: getServerUrl(),
      authToken: authToken,
      headers: getHeaders(),
      connectTimeout: getConnectTimeout(),
      pingTimeout: getPingTimeout(),
      pingInterval: getPingInterval(),
      transports: ['websocket'],
    );
  }

  /// Создание конфигурации только для Long Polling
  static SocketIOConfig createPollingOnly({String? authToken}) {
    return SocketIOConfig(
      serverUrl: getServerUrl(),
      authToken: authToken,
      headers: getHeaders(),
      connectTimeout: getConnectTimeout(),
      pingTimeout: getPingTimeout(),
      pingInterval: getPingInterval(),
      transports: ['polling'],
    );
  }
}