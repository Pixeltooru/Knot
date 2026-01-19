import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'socket_manager.dart';
import 'socket_provider.dart';
import 'socket_service.dart';
import 'socket_state.dart';

/// Расширения для удобной работы с Socket.IO

/// Расширение для WidgetRef
extension SocketWidgetRefExtension on WidgetRef {
  /// Получить сервис сокета
  SocketService get socket => read(socketServiceProvider);
  
  /// Получить контроллер сокета
  SocketController get socketController => read(socketControllerProvider.notifier);
  
  /// Получить менеджер сокета
  SocketManager get socketManager => SocketManager.instance;
  
  /// Подписаться на событие сокета
  StreamSubscription<T> subscribeToSocket<T>(
    String event,
    void Function(T data) callback, {
    bool Function(T data)? where,
  }) {
    return socketManager.subscribe<T>(event, callback, where: where);
  }
  
  /// Подписаться на сообщения в чате
  StreamSubscription<Map<String, dynamic>> subscribeToChat(
    String chatId,
    void Function(Map<String, dynamic> message) onMessage,
  ) {
    return socketManager.subscribeToChat(chatId, onMessage);
  }
}

/// Расширение для Ref
extension SocketRefExtension on Ref {
  /// Получить сервис сокета
  SocketService get socket => read(socketServiceProvider);
  
  /// Получить контроллер сокета
  SocketController get socketController => read(socketControllerProvider.notifier);
  
  /// Получить менеджер сокета
  SocketManager get socketManager => SocketManager.instance;
}

/// Расширение для SocketState
extension SocketStateExtension on SocketState {
  /// Получить цвет состояния для UI
  Color get statusColor {
    switch (connectionState) {
      case SocketConnectionState.connected:
        return const Color(0xFF4CAF50); // Зеленый
      case SocketConnectionState.connecting:
      case SocketConnectionState.reconnecting:
        return const Color(0xFFFF9800); // Оранжевый
      case SocketConnectionState.error:
        return const Color(0xFFF44336); // Красный
      case SocketConnectionState.disconnected:
        return const Color(0xFF9E9E9E); // Серый
    }
  }
  
  /// Получить текст состояния для UI
  String get statusText {
    switch (connectionState) {
      case SocketConnectionState.connected:
        return isAuthenticated ? 'Подключен' : 'Подключен (не авторизован)';
      case SocketConnectionState.connecting:
        return 'Подключение...';
      case SocketConnectionState.reconnecting:
        return 'Переподключение... ($reconnectAttempts/$maxReconnectAttempts)';
      case SocketConnectionState.error:
        return 'Ошибка: ${error ?? 'Неизвестная ошибка'}';
      case SocketConnectionState.disconnected:
        return 'Отключен';
    }
  }
  
  /// Получить иконку состояния для UI
  IconData get statusIcon {
    switch (connectionState) {
      case SocketConnectionState.connected:
        return Icons.wifi;
      case SocketConnectionState.connecting:
      case SocketConnectionState.reconnecting:
        return Icons.wifi_find;
      case SocketConnectionState.error:
        return Icons.wifi_off;
      case SocketConnectionState.disconnected:
        return Icons.wifi_off_outlined;
    }
  }
}

/// Расширение для DateTime
extension SocketDateTimeExtension on DateTime {
  /// Форматирование времени для сокета
  String toSocketTimestamp() {
    return toIso8601String();
  }
  
  /// Создание DateTime из timestamp сокета
  static DateTime fromSocketTimestamp(String timestamp) {
    return DateTime.parse(timestamp);
  }
}

/// Расширение для Map (сообщения)
extension SocketMessageExtension on Map<String, dynamic> {
  /// Получить ID сообщения
  String? get messageId => this['id'] as String?;
  
  /// Получить ID чата
  String? get chatId => this['chatId'] as String?;
  
  /// Получить текст сообщения
  String? get messageText => this['message'] as String?;
  
  /// Получить тип сообщения
  String? get messageType => this['type'] as String?;
  
  /// Получить ID отправителя
  String? get senderId => this['senderId'] as String?;
  
  /// Получить timestamp сообщения
  DateTime? get messageTimestamp {
    final timestamp = this['timestamp'] as String?;
    return timestamp != null ? DateTime.parse(timestamp) : null;
  }
  
  /// Получить метаданные сообщения
  Map<String, dynamic>? get messageMetadata => 
      this['metadata'] as Map<String, dynamic>?;
  
  /// Проверить, является ли сообщение системным
  bool get isSystemMessage => messageType == 'system';
  
  /// Проверить, является ли сообщение текстовым
  bool get isTextMessage => messageType == 'text' || messageType == null;
  
  /// Проверить, является ли сообщение медиа
  bool get isMediaMessage => 
      messageType == 'image' || 
      messageType == 'video' || 
      messageType == 'audio' ||
      messageType == 'file';
}