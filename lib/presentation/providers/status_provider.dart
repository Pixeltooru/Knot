import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/remote/api_service.dart';
import '../../core/di/service_locator.dart';
import '../../core/utils/logger.dart';
import '../../core/utils/id_parser.dart';
// Websocket provider removed

/// Модель статуса пользователя
class UserStatusModel {
  final int userId;
  final String status; // online, offline, away
  final String lastSeen;
  final int? isTypingInChat;

  UserStatusModel({
    required this.userId,
    required this.status,
    required this.lastSeen,
    this.isTypingInChat,
  });

  factory UserStatusModel.fromJson(Map<String, dynamic> json) {
    return UserStatusModel(
      userId: json['user_id'],
      status: json['status'],
      lastSeen: json['last_seen'],
      isTypingInChat: json['is_typing_in_chat'],
    );
  }

  bool get isOnline => status == 'online';
  bool get isTyping => isTypingInChat != null;

  UserStatusModel copyWith({
    int? userId,
    String? status,
    String? lastSeen,
    int? isTypingInChat,
  }) {
    return UserStatusModel(
      userId: userId ?? this.userId,
      status: status ?? this.status,
      lastSeen: lastSeen ?? this.lastSeen,
      isTypingInChat: isTypingInChat ?? this.isTypingInChat,
    );
  }
}

/// Состояние статусов
class StatusState {
  final UserStatusModel? myStatus;
  final Map<int, UserStatusModel> contactStatuses;
  final Map<int, bool> typingUsers; // userId -> isTyping
  final bool isLoading;
  final String? error;

  StatusState({
    this.myStatus,
    this.contactStatuses = const {},
    this.typingUsers = const {},
    this.isLoading = false,
    this.error,
  });

  StatusState copyWith({
    UserStatusModel? myStatus,
    Map<int, UserStatusModel>? contactStatuses,
    Map<int, bool>? typingUsers,
    bool? isLoading,
    String? error,
  }) {
    return StatusState(
      myStatus: myStatus ?? this.myStatus,
      contactStatuses: contactStatuses ?? this.contactStatuses,
      typingUsers: typingUsers ?? this.typingUsers,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  /// Получить статус контакта
  UserStatusModel? getContactStatus(int userId) {
    return contactStatuses[userId];
  }

  /// Проверить, печатает ли пользователь
  bool isUserTyping(int userId) {
    return typingUsers[userId] ?? false;
  }
}

/// Провайдер управления статусами
class StatusNotifier extends StateNotifier<StatusState> {
  final ApiService _apiService;
  StreamSubscription? _statusChangeSubscription;
  StreamSubscription? _typingSubscription;
  StreamSubscription? _readStatusSubscription;
  Timer? _typingTimer;

  StatusNotifier(this._apiService) : super(StatusState()) {
    _initWebSocketListeners();
  }

  /// Инициализация слушателей WebSocket (removed)
  void _initWebSocketListeners() {
    // WebSocket listeners removed
  }

  /// Загрузить мой статус
  Future<void> loadMyStatus() async {
    try {
      // Use updateStatus to get current status
      final response = await _apiService.updateStatus({});
      final status = UserStatusModel.fromJson(response);
      
      state = state.copyWith(myStatus: status);
      AppLogger.i('My status loaded: ${status.status}', 'Status');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load my status', 'Status', e, stackTrace);
      state = state.copyWith(error: e.toString());
    }
  }

  /// Загрузить статусы контактов
  Future<void> loadContactStatuses() async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      
      // Get user statuses for contacts
      final contactIds = state.contactStatuses.keys.map((id) => id.toString()).toList();
      if (contactIds.isEmpty) {
        state = state.copyWith(isLoading: false);
        return;
      }
      
      final userStatuses = await _apiService.getUserStatuses(contactIds);
      
      final Map<int, UserStatusModel> statusMap = {};
      for (final userStatus in userStatuses) {
        // ✅ ИСПРАВЛЕНО: Безопасный парсинг user_id с валидацией
        final userId = IdParser.tryParseInt(userStatus.userId);
        if (userId == null) {
          AppLogger.w('⚠️ Invalid user_id in status response: ${userStatus.userId}', 'Status');
          continue; // Пропускаем некорректные записи
        }
        
        final status = UserStatusModel.fromJson({
          'user_id': userId,
          'status': userStatus.isOnline ? 'online' : 'offline',
          'last_seen': userStatus.lastSeen?.toIso8601String() ?? '',
          'is_typing_in_chat': null,
        });
        statusMap[status.userId] = status;
      }
      
      state = state.copyWith(
        contactStatuses: statusMap,
        isLoading: false,
      );
      
      AppLogger.i('Loaded ${statusMap.length} contact statuses', 'Status');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load contact statuses', 'Status', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Установить статус печатания
  Future<void> setTypingStatus({int? chatId}) async {
    try {
      // Update typing status
      await _apiService.updateStatus({
        if (chatId != null) 'typing_in_chat': chatId,
      });
      
      // Если начинаем печатать, устанавливаем таймер для автоостановки
      if (chatId != null) {
        _typingTimer?.cancel();
        _typingTimer = Timer(const Duration(seconds: 5), () {
          setTypingStatus(); // Остановить печатание
        });
      } else {
        _typingTimer?.cancel();
      }
      
      AppLogger.i('Typing status set: ${chatId != null ? 'start' : 'stop'}', 'Status');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set typing status', 'Status', e, stackTrace);
    }
  }

  /// Отметить сообщения как прочитанные
  Future<void> markMessagesRead({
    required int chatId,
    required String messageId,
  }) async {
    try {
      // Mark messages as read - use updateStatus
      await _apiService.updateStatus({
        'last_read_message': messageId,
        'chat_id': chatId,
      });
      
      AppLogger.i('Messages marked as read in chat $chatId', 'Status');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to mark messages as read', 'Status', e, stackTrace);
    }
  }

  /// Установить статус онлайн
  Future<void> setOnlineStatus() async {
    try {
      await _apiService.updateStatus({'is_online': true});
      
      if (state.myStatus != null) {
        state = state.copyWith(
          myStatus: state.myStatus!.copyWith(status: 'online'),
        );
      }
      
      AppLogger.i('Status set to online', 'Status');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set online status', 'Status', e, stackTrace);
    }
  }

  /// Установить статус оффлайн
  Future<void> setOfflineStatus() async {
    try {
      await _apiService.updateStatus({'is_online': false});
      
      if (state.myStatus != null) {
        state = state.copyWith(
          myStatus: state.myStatus!.copyWith(status: 'offline'),
        );
      }
      
      AppLogger.i('Status set to offline', 'Status');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to set offline status', 'Status', e, stackTrace);
    }
  }

  /// Обработка изменения статуса
  /// Очистить ошибку
  void clearError() {
    state = state.copyWith(error: null);
  }

  @override
  void dispose() {
    _statusChangeSubscription?.cancel();
    _typingSubscription?.cancel();
    _readStatusSubscription?.cancel();
    _typingTimer?.cancel();
    super.dispose();
  }
}

/// Провайдер статусов
final statusProvider = StateNotifierProvider<StatusNotifier, StatusState>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return StatusNotifier(apiService);
});
