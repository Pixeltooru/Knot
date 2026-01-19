import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Состояние ошибки токена
class TokenErrorState {
  final bool hasError;
  final String? errorCode;
  final String? errorMessage;
  final DateTime? timestamp;

  TokenErrorState({
    this.hasError = false,
    this.errorCode,
    this.errorMessage,
    this.timestamp,
  });

  TokenErrorState copyWith({
    bool? hasError,
    String? errorCode,
    String? errorMessage,
    DateTime? timestamp,
  }) {
    return TokenErrorState(
      hasError: hasError ?? this.hasError,
      errorCode: errorCode ?? this.errorCode,
      errorMessage: errorMessage ?? this.errorMessage,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

/// Провайдер для управления ошибками токена
class TokenErrorNotifier extends StateNotifier<TokenErrorState> {
  TokenErrorNotifier() : super(TokenErrorState());

  /// Установить ошибку токена
  void setError({
    required String errorCode,
    required String errorMessage,
  }) {
    state = TokenErrorState(
      hasError: true,
      errorCode: errorCode,
      errorMessage: errorMessage,
      timestamp: DateTime.now(),
    );
  }

  /// Очистить ошибку
  void clearError() {
    state = TokenErrorState();
  }

  /// Проверить, нужно ли показывать предупреждение
  bool shouldShowWarning() {
    if (!state.hasError) return false;
    
    // Показываем предупреждение только если ошибка свежая (не старше 5 минут)
    if (state.timestamp != null) {
      final difference = DateTime.now().difference(state.timestamp!);
      return difference.inMinutes < 5;
    }
    
    return true;
  }
}

/// Глобальный провайдер ошибок токена
final tokenErrorProvider = StateNotifierProvider<TokenErrorNotifier, TokenErrorState>((ref) {
  return TokenErrorNotifier();
});
