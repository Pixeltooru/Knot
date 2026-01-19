import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/user_status_model.dart';
import '../../core/utils/logger.dart';
// SocketIO client removed
// Websocket connection provider removed

/// Состояние статусов пользователей
class UserStatusState {
  final Map<String, UserStatusInfo> statuses;
  final String? currentChatId; // ID чата, в котором сейчас находится пользователь

  UserStatusState({
    this.statuses = const {},
    this.currentChatId,
  });

  UserStatusState copyWith({
    Map<String, UserStatusInfo>? statuses,
    String? currentChatId,
  }) {
    return UserStatusState(
      statuses: statuses ?? this.statuses,
      currentChatId: currentChatId,
    );
  }

  /// Получить статус пользователя
  UserStatusInfo? getStatus(String userId) => statuses[userId];
}

/// Провайдер управления статусами пользователей
class UserStatusNotifier extends StateNotifier<UserStatusState> {
  // SocketIO client removed
  Timer? _typingTimer;

  UserStatusNotifier() : super(UserStatusState());

  /// Обновить статус пользователя
  void updateUserStatus(String userId, UserStatus status, {String? customText}) {
    final newStatuses = Map<String, UserStatusInfo>.from(state.statuses);
    final currentStatus = newStatuses[userId];

    newStatuses[userId] = UserStatusInfo(
      userId: userId,
      status: status,
      customText: customText,
      lastSeen: status == UserStatus.offline ? DateTime.now() : null,
      isTyping: currentStatus?.isTyping ?? false,
    );

    state = state.copyWith(statuses: newStatuses);
    AppLogger.d('👤 Status updated: $userId → ${status.displayName}', 'UserStatus');
  }

  /// Установить индикатор "печатает"
  void setTyping(String userId, bool isTyping) {
    final newStatuses = Map<String, UserStatusInfo>.from(state.statuses);
    final currentStatus = newStatuses[userId] ?? UserStatusInfo(userId: userId);

    newStatuses[userId] = currentStatus.copyWith(isTyping: isTyping);
    state = state.copyWith(statuses: newStatuses);

    AppLogger.d('⌨️ Typing: $userId → $isTyping', 'UserStatus');

    // Автоматически сбрасываем через 5 секунд
    if (isTyping) {
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 5), () {
        setTyping(userId, false);
      });
    }
  }

  /// Установить текущий чат (для оптимизации typing)
  void setCurrentChat(String? chatId) {
    state = state.copyWith(currentChatId: chatId);
    
    // WebSocket sending removed

    AppLogger.d('💬 Current chat: $chatId', 'UserStatus');
  }

  /// Отправить индикатор "печатает"
  void sendTyping(String targetUserId, bool isTyping, {String? chatId}) {
    // WebSocket sending removed
    AppLogger.d('⌨️ Typing indicator removed (WebSocket not available)', 'UserStatus');
  }

  /// Установить свой статус
  void setMyStatus(UserStatus status, {String? customText}) {
    // WebSocket connection removed
    AppLogger.d('Status setting removed (WebSocket not available)', 'UserStatus');
  }

  /// Обработать входящее сообщение о статусе
  void handleStatusMessage(Map<String, dynamic> message) {
    final type = message['type'];

    switch (type) {
      case 'typing':
        final from = message['from']?.toString();
        final isTyping = message['typing'] == true;
        if (from != null) {
          setTyping(from, isTyping);
        }
        break;

      case 'user_status':
        final userId = message['user_id']?.toString();
        final statusStr = message['status']?.toString();
        final customText = message['custom_text']?.toString();
        
        if (userId != null && statusStr != null) {
          final status = UserStatusExtension.fromString(statusStr);
          updateUserStatus(userId, status, customText: customText);
        }
        break;
    }
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    super.dispose();
  }
}

/// Провайдер статусов пользователей
final userStatusProvider = StateNotifierProvider<UserStatusNotifier, UserStatusState>((ref) {
  // WebSocket client removed
  return UserStatusNotifier();
});
