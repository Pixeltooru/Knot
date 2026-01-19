import 'package:connectivity_plus/connectivity_plus.dart';
import '../utils/logger.dart';

/// Проверка состояния сетевого соединения
class NetworkChecker {
  static const String _logTag = 'NetworkChecker';
  
  static final NetworkChecker _instance = NetworkChecker._internal();
  
  final Connectivity _connectivity = Connectivity();
  
  factory NetworkChecker() {
    return _instance;
  }
  
  NetworkChecker._internal();
  
  /// Проверяет есть ли интернет соединение
  Future<bool> hasInternetConnection() async {
    try {
      final result = await _connectivity.checkConnectivity();
      
      // ✅ ИСПРАВЛЕНО: Добавлен ConnectivityResult.other для VPN, прокси и других типов соединений
      final isConnected = result.contains(ConnectivityResult.mobile) ||
                         result.contains(ConnectivityResult.wifi) ||
                         result.contains(ConnectivityResult.ethernet) ||
                         result.contains(ConnectivityResult.other);  // ✅ VPN, proxy, tethering
      
      AppLogger.d(
        'Network status: ${isConnected ? "✅ Connected" : "❌ Disconnected"} ($result)',
        _logTag,
      );
      
      return isConnected;
    } catch (e) {
      AppLogger.e('Failed to check connectivity', _logTag, e);
      return false;
    }
  }
  
  /// Получает поток изменений состояния сети
  Stream<List<ConnectivityResult>> get connectivityStream {
    return _connectivity.onConnectivityChanged;
  }
  
  /// Ждет восстановления интернета с callback
  /// Вызывает callback при восстановлении или timeout
  Future<bool> waitForConnection({
    Duration timeout = const Duration(seconds: 30),
    Function(String message)? onStatusChanged,
  }) async {
    AppLogger.i('⏳ Waiting for internet connection...', _logTag);
    onStatusChanged?.call('Waiting for internet connection...');
    
    final startTime = DateTime.now();
    
    while (DateTime.now().difference(startTime) < timeout) {
      if (await hasInternetConnection()) {
        AppLogger.i('✅ Internet connection restored', _logTag);
        onStatusChanged?.call('Internet connection restored');
        return true;
      }
      
      await Future.delayed(const Duration(seconds: 1));
    }
    
    AppLogger.w('❌ Timeout waiting for internet connection', _logTag);
    onStatusChanged?.call('Failed to restore internet connection');
    return false;
  }
}

final networkChecker = NetworkChecker();
