import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';
import '../../core/utils/id_parser.dart';
import '../../core/di/service_locator.dart';

/// Состояние входящих запросов на подписку
class SubscriptionRequestsState {
  final List<Map<String, dynamic>> requests;
  final bool isLoading;
  final String? error;
  final DateTime? lastUpdated;

  SubscriptionRequestsState({
    this.requests = const [],
    this.isLoading = false,
    this.error,
    this.lastUpdated,
  });

  SubscriptionRequestsState copyWith({
    List<Map<String, dynamic>>? requests,
    bool? isLoading,
    String? error,
    DateTime? lastUpdated,
  }) {
    return SubscriptionRequestsState(
      requests: requests ?? this.requests,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// Notifier для управления входящими запросами на подписку
class SubscriptionRequestsNotifier extends StateNotifier<SubscriptionRequestsState> {
  final Ref _ref;
  Timer? _refreshTimer;
  static const Duration _refreshInterval = Duration(minutes: 1);

  SubscriptionRequestsNotifier(this._ref) : super(SubscriptionRequestsState()) {
    _startPeriodicRefresh();
  }

  /// Начать периодическую проверку каждую минуту
  void _startPeriodicRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) {
      _loadRequests();
    });
    // Загружаем сразу при инициализации
    _loadRequests();
  }

  /// Загрузить входящие запросы с сервера
  Future<void> _loadRequests() async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      
      final apiService = _ref.read(apiServiceProvider);
      final response = await apiService.getSubscriptionRequests();
      
      AppLogger.i('✅ Loaded ${response.length} subscription requests', 'SubscriptionRequests');
      
      // Логируем структуру данных для отладки
      if (response.isNotEmpty) {
        AppLogger.d('First request structure: ${response.first}', 'SubscriptionRequests');
      }
      
      state = state.copyWith(
        requests: response,
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      AppLogger.e('Failed to load subscription requests: $e', 'SubscriptionRequests');
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Добавить входящий запрос (из WebSocket)
  void addRequest(Map<String, dynamic> request) {
    // ✅ ИСПРАВЛЕНО: Используем IdParser для извлечения и валидации user_id
    final userId = IdParser.extractUserId(request);
    
    if (userId == null || !IdParser.isValidUserId(userId)) {
      IdParser.logInvalidId('SubscriptionRequests.addRequest', request);
      AppLogger.w('Cannot add subscription request: invalid user_id in $request', 'SubscriptionRequests');
      return;
    }
    
    // Проверяем что такого запроса еще нет
    if (!state.requests.any((r) {
      final existingId = IdParser.extractUserId(r);
      return existingId == userId;
    })) {
      AppLogger.i('🔔 New subscription request from $userId', 'SubscriptionRequests');
      
      // Нормализуем запрос перед добавлением
      final normalizedRequest = {
        'unique_id': userId,
        'user_id': userId,
        'username': request['username'] ?? request['user_name'] ?? request['from_name'] ?? request['requester_name'] ?? userId,
        ...request, // Сохраняем остальные поля
      };
      
      state = state.copyWith(
        requests: [...state.requests, normalizedRequest],
        lastUpdated: DateTime.now(),
      );
    }
  }

  /// Удалить запрос после принятия/отклонения
  void removeRequest(String userId) {
    // ✅ ИСПРАВЛЕНО: Валидация user_id перед удалением
    if (!IdParser.isValidUserId(userId)) {
      IdParser.logInvalidId('SubscriptionRequests.removeRequest', userId);
      AppLogger.w('Cannot remove subscription request: invalid user_id $userId', 'SubscriptionRequests');
      return;
    }
    
    state = state.copyWith(
      requests: state.requests.where((r) {
        final requestUserId = IdParser.extractUserId(r);
        return requestUserId != userId;
      }).toList(),
    );
  }

  /// Обновить запросы вручную
  Future<void> refreshRequests() async {
    await _loadRequests();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}

/// Провайдер для управления входящими запросами на подписку
final subscriptionRequestsProvider = StateNotifierProvider<SubscriptionRequestsNotifier, SubscriptionRequestsState>((ref) {
  return SubscriptionRequestsNotifier(ref);
});

/// Провайдер для получения входящих запросов (для совместимости)
final subscriptionRequestsListProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  try {
    final apiService = ref.watch(apiServiceProvider);
    
    final response = await apiService.getSubscriptionRequests();
    AppLogger.i('Loaded ${response.length} subscription requests', 'SubscriptionRequests');
    
    return response;
  } catch (e) {
    AppLogger.e('Failed to load subscription requests: $e', 'SubscriptionRequests');
    return [];
  }
});

/// Провайдер для подтверждения подписки
final confirmSubscriptionProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, userId) async {
  try {
    AppLogger.d('confirmSubscriptionProvider called with userId: $userId (type: ${userId.runtimeType})', 'SubscriptionRequests');
    
    final apiService = ref.watch(apiServiceProvider);
    
    final response = await apiService.confirmSubscribe({'user_id': userId});
    AppLogger.i('Subscription confirmed for user: $userId', 'SubscriptionRequests');
    
    // Обновляем список запросов
    ref.invalidate(subscriptionRequestsProvider);
    
    return response;
  } catch (e) {
    AppLogger.e('Failed to confirm subscription: $e', 'SubscriptionRequests');
    rethrow;
  }
});

/// Провайдер для отклонения подписки
final rejectSubscriptionProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, userId) async {
  try {
    final apiService = ref.watch(apiServiceProvider);
    
    final response = await apiService.rejectSubscribe({'user_id': userId});
    AppLogger.i('Subscription rejected for user: $userId', 'SubscriptionRequests');
    
    // Обновляем список запросов
    ref.invalidate(subscriptionRequestsProvider);
    
    return response;
  } catch (e) {
    AppLogger.e('Failed to reject subscription: $e', 'SubscriptionRequests');
    rethrow;
  }
});
