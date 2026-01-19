import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_manager.dart';
import '../../core/utils/logger.dart';

/// Состояние управления блокировкой пользователей
class UserBlockingState {
  final List<String> blockedUsers;
  final bool isLoading;
  final String? error;

  UserBlockingState({
    this.blockedUsers = const [],
    this.isLoading = false,
    this.error,
  });

  UserBlockingState copyWith({
    List<String>? blockedUsers,
    bool? isLoading,
    String? error,
  }) {
    return UserBlockingState(
      blockedUsers: blockedUsers ?? this.blockedUsers,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Провайдер управления блокировкой пользователей
class UserBlockingNotifier extends StateNotifier<UserBlockingState> {
  UserBlockingNotifier() : super(UserBlockingState());

  /// Загрузить список заблокированных пользователей
  Future<void> loadBlockedUsers() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final blockedUsers = await apiManager.userBlockingApi.getBlockedUsers();

      state = state.copyWith(
        blockedUsers: blockedUsers,
        isLoading: false,
      );

      AppLogger.i('Loaded ${blockedUsers.length} blocked users', 'UserBlocking');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load blocked users', 'UserBlocking', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Заблокировать пользователя
  Future<bool> blockUser(String uniqueId) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      await apiManager.userBlockingApi.blockUser(uniqueId);

      // Добавляем в список заблокированных
      final updatedList = [...state.blockedUsers, uniqueId];
      state = state.copyWith(
        blockedUsers: updatedList,
        isLoading: false,
      );

      AppLogger.i('User blocked: $uniqueId', 'UserBlocking');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to block user: $uniqueId', 'UserBlocking', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Разблокировать пользователя
  Future<bool> unblockUser(String uniqueId) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      await apiManager.userBlockingApi.unblockUser(uniqueId);

      // Удаляем из списка заблокированных
      final updatedList = state.blockedUsers
          .where((id) => id != uniqueId)
          .toList();
      state = state.copyWith(
        blockedUsers: updatedList,
        isLoading: false,
      );

      AppLogger.i('User unblocked: $uniqueId', 'UserBlocking');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to unblock user: $uniqueId', 'UserBlocking', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Проверить заблокирован ли пользователь
  bool isUserBlocked(String uniqueId) {
    return state.blockedUsers.contains(uniqueId);
  }

  /// Очистить ошибку
  void clearError() {
    state = state.copyWith(error: null);
  }
}

final userBlockingProvider =
    StateNotifierProvider<UserBlockingNotifier, UserBlockingState>((ref) {
  return UserBlockingNotifier();
});
