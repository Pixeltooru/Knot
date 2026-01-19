import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';

/// Состояние сети
enum NetworkStatus {
  online,
  offline,
  checking,
}

/// Модель состояния сети
class NetworkState {
  final NetworkStatus status;
  final String? error;
  final DateTime? lastChecked;

  NetworkState({
    this.status = NetworkStatus.checking,
    this.error,
    this.lastChecked,
  });

  NetworkState copyWith({
    NetworkStatus? status,
    String? error,
    DateTime? lastChecked,
  }) {
    return NetworkState(
      status: status ?? this.status,
      error: error,
      lastChecked: lastChecked ?? this.lastChecked,
    );
  }

  bool get isOnline => status == NetworkStatus.online;
  bool get isOffline => status == NetworkStatus.offline;
}

/// Сервис проверки сети
class NetworkService extends StateNotifier<NetworkState> {
  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _checkTimer;

  NetworkService(this._connectivity) : super(NetworkState()) {
    _init();
  }

  void _init() {
    // Первоначальная проверка
    checkConnectivity();

    // Подписываемся на изменения состояния сети
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      AppLogger.i('Connectivity changed: $results', 'Network');
      checkConnectivity();
    });

    // Периодическая проверка каждые 30 секунд
    _checkTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      checkConnectivity();
    });
  }

  /// Проверить подключение к интернету
  Future<void> checkConnectivity() async {
    try {
      state = state.copyWith(status: NetworkStatus.checking);

      // Проверяем состояние подключения
      final results = await _connectivity.checkConnectivity();
      
      if (results.contains(ConnectivityResult.none)) {
        state = NetworkState(
          status: NetworkStatus.offline,
          error: 'Нет подключения к интернету',
          lastChecked: DateTime.now(),
        );
        AppLogger.w('No internet connection', 'Network');
        return;
      }

      // Проверяем реальное подключение через DNS lookup
      try {
        final result = await InternetAddress.lookup('google.com')
            .timeout(const Duration(seconds: 5));
        
        if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
          state = NetworkState(
            status: NetworkStatus.online,
            lastChecked: DateTime.now(),
          );
          AppLogger.i('Internet connection: OK', 'Network');
        } else {
          state = NetworkState(
            status: NetworkStatus.offline,
            error: 'Не удалось подключиться к интернету',
            lastChecked: DateTime.now(),
          );
          AppLogger.w('Internet lookup failed', 'Network');
        }
      } on SocketException catch (e) {
        state = NetworkState(
          status: NetworkStatus.offline,
          error: 'Ошибка сети: ${e.message}',
          lastChecked: DateTime.now(),
        );
        AppLogger.w('Socket exception during connectivity check', 'Network', e);
      } on TimeoutException {
        state = NetworkState(
          status: NetworkStatus.offline,
          error: 'Таймаут подключения',
          lastChecked: DateTime.now(),
        );
        AppLogger.w('Timeout during connectivity check', 'Network');
      }
    } catch (e) {
      state = NetworkState(
        status: NetworkStatus.offline,
        error: 'Ошибка проверки сети: $e',
        lastChecked: DateTime.now(),
      );
      AppLogger.e('Error checking connectivity', 'Network', e);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _checkTimer?.cancel();
    super.dispose();
  }
}

/// Провайдер сервиса сети
final networkServiceProvider = StateNotifierProvider<NetworkService, NetworkState>((ref) {
  return NetworkService(Connectivity());
});
