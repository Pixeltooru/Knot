import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../../domain/services/background_token_refresh_service.dart'; // TODO: Use when implementing full functionality

/// Provider для Background Token Refresh Service
final backgroundTokenRefreshServiceProvider = StateNotifierProvider<BackgroundTokenRefreshNotifier, BackgroundTokenRefreshState>((ref) {
  return BackgroundTokenRefreshNotifier();
});

/// Состояние сервиса обновления токенов
class BackgroundTokenRefreshState {
  final bool isRefreshing;
  final String? lastError;
  final DateTime? lastRefresh;

  const BackgroundTokenRefreshState({
    this.isRefreshing = false,
    this.lastError,
    this.lastRefresh,
  });

  BackgroundTokenRefreshState copyWith({
    bool? isRefreshing,
    String? lastError,
    DateTime? lastRefresh,
  }) {
    return BackgroundTokenRefreshState(
      isRefreshing: isRefreshing ?? this.isRefreshing,
      lastError: lastError ?? this.lastError,
      lastRefresh: lastRefresh ?? this.lastRefresh,
    );
  }
}

/// Notifier для управления обновлением токенов
class BackgroundTokenRefreshNotifier extends StateNotifier<BackgroundTokenRefreshState> {
  BackgroundTokenRefreshNotifier() : super(const BackgroundTokenRefreshState());

  // final _service = BackgroundTokenRefreshService(); // TODO: Use when implementing full functionality

  /// Запросить обновление токена
  Future<void> refreshToken() async {
    if (state.isRefreshing) return;

    state = state.copyWith(isRefreshing: true, lastError: null);

    try {
      // TODO: Получить apiService и storage из других провайдеров
      // await _service.refreshTokenNow(apiService: apiService, storage: storage);
      
      state = state.copyWith(
        isRefreshing: false,
        lastRefresh: DateTime.now(),
      );
    } catch (e) {
      state = state.copyWith(
        isRefreshing: false,
        lastError: e.toString(),
      );
    }
  }
}