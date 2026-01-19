import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/remote/api_service.dart';
import '../../core/di/service_locator.dart';
import '../../core/utils/logger.dart';

/// Модель сессии
class SessionModel {
  final int id;
  final String deviceType;
  final String? deviceName;
  final String? ipAddress;
  final String createdAt;
  final String lastActivity;
  final bool isCurrent;

  SessionModel({
    required this.id,
    required this.deviceType,
    this.deviceName,
    this.ipAddress,
    required this.createdAt,
    required this.lastActivity,
    required this.isCurrent,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: json['id'],
      deviceType: json['device_type'],
      deviceName: json['device_name'],
      ipAddress: json['ip_address'],
      createdAt: json['created_at'],
      lastActivity: json['last_activity'],
      isCurrent: json['is_current'] ?? false,
    );
  }

  String get deviceIcon {
    switch (deviceType) {
      case 'phone':
        return '📱';
      case 'tablet':
        return '📱';
      case 'pc':
        return '💻';
      case 'web':
        return '🌐';
      default:
        return '📱';
    }
  }

  String get deviceDisplayName {
    if (deviceName != null && deviceName!.isNotEmpty) {
      return deviceName!;
    }
    switch (deviceType) {
      case 'phone':
        return 'Мобильное устройство';
      case 'tablet':
        return 'Планшет';
      case 'pc':
        return 'Компьютер';
      case 'web':
        return 'Веб-браузер';
      default:
        return 'Неизвестное устройство';
    }
  }
}

/// Состояние сессий
class SessionState {
  final List<SessionModel> sessions;
  final bool isLoading;
  final String? error;

  SessionState({
    this.sessions = const [],
    this.isLoading = false,
    this.error,
  });

  SessionState copyWith({
    List<SessionModel>? sessions,
    bool? isLoading,
    String? error,
  }) {
    return SessionState(
      sessions: sessions ?? this.sessions,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Провайдер управления сессиями
class SessionNotifier extends StateNotifier<SessionState> {
  final ApiService _apiService;

  SessionNotifier(this._apiService) : super(SessionState());

  /// Загрузить список сессий
  Future<void> loadSessions() async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      
      final sessionsData = await _apiService.getSessions();
      
      final sessions = sessionsData
          .map((json) => SessionModel.fromJson(json))
          .toList();
      
      state = state.copyWith(
        sessions: sessions,
        isLoading: false,
      );
      
      AppLogger.i('Loaded ${sessions.length} sessions', 'Sessions');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load sessions', 'Sessions', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Удалить сессию
  Future<bool> deleteSession(int sessionId) async {
    try {
      // ✅ КРИТИЧЕСКОЕ: Используем правильный endpoint DELETE /sessions/{session_id}
      await _apiService.deleteSession(sessionId);
      
      // Удаляем сессию из локального состояния
      final updatedSessions = state.sessions
          .where((session) => session.id != sessionId)
          .toList();
      
      state = state.copyWith(sessions: updatedSessions);
      
      AppLogger.i('✅ Session $sessionId deleted from server and local state', 'Sessions');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('❌ Failed to delete session $sessionId', 'Sessions', e, stackTrace);
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  /// Удалить все сессии кроме текущей
  Future<bool> revokeAllSessions() async {
    try {
      final response = await _apiService.revokeAllSessions();
      final revokedCount = response['revoked_count'] ?? 0;
      
      // Оставляем только текущую сессию
      final currentSession = state.sessions
          .where((session) => session.isCurrent)
          .toList();
      
      state = state.copyWith(sessions: currentSession);
      
      AppLogger.i('Revoked $revokedCount sessions', 'Sessions');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to revoke all sessions', 'Sessions', e, stackTrace);
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  /// Очистить ошибку
  void clearError() {
    state = state.copyWith(error: null);
  }
}

/// Провайдер сессий
final sessionProvider = StateNotifierProvider<SessionNotifier, SessionState>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return SessionNotifier(apiService);
});
