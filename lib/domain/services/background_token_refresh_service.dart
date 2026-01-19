import 'dart:async';
import 'dart:convert';
import '../../core/utils/logger.dart';
import '../../data/remote/api_service.dart';
import '../services/storage_service.dart';

/// Сервис для фоновой переавторизации при истечении токена
class BackgroundTokenRefreshService {
  static final BackgroundTokenRefreshService _instance = BackgroundTokenRefreshService._internal();
  
  factory BackgroundTokenRefreshService() {
    return _instance;
  }
  
  BackgroundTokenRefreshService._internal();
  
  Timer? _refreshTimer;
  bool _isRefreshing = false;
  
  /// Инициализировать сервис
  Future<void> initialize({
    required ApiService apiService,
    required StorageServiceExtended storage,
  }) async {
    AppLogger.i('🔄 [BG_TOKEN] Initializing background token refresh service', 'BGToken');
    
    // На всех платформах запускаем периодическую проверку
    _startPeriodicRefresh(apiService, storage);
  }
  
  /// Запустить периодическую проверку токена
  void _startPeriodicRefresh(
    ApiService apiService,
    StorageServiceExtended storage,
  ) {
    _refreshTimer?.cancel();
    
    // Проверяем токен каждые 5 минут
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
      await _checkAndRefreshToken(apiService, storage);
    });
    
    AppLogger.i('🔄 [BG_TOKEN] Periodic token refresh started (every 5 minutes)', 'BGToken');
  }
  
  /// Парсить JWT токен и получить exp (время истечения)
  int? _getTokenExpiration(String token) {
    try {
      // JWT состоит из 3 частей: header.payload.signature
      final parts = token.split('.');
      if (parts.length != 3) {
        AppLogger.w('Invalid JWT format', 'BGToken');
        return null;
      }
      
      // Декодируем payload (вторая часть)
      final payload = parts[1];
      
      // Добавляем padding если нужно
      final paddedPayload = payload + ('=' * (4 - payload.length % 4));
      
      final decoded = utf8.decode(base64Url.decode(paddedPayload));
      final json = jsonDecode(decoded) as Map<String, dynamic>;
      
      // Получаем exp (время истечения в секундах)
      final exp = json['exp'] as int?;
      return exp;
    } catch (e) {
      AppLogger.e('Error parsing JWT token', 'BGToken', e);
      return null;
    }
  }
  
  /// Проверить и обновить токен если нужно
  Future<void> _checkAndRefreshToken(
    ApiService apiService,
    StorageServiceExtended storage,
  ) async {
    try {
      final token = await storage.getAuthToken();
      if (token == null) {
        AppLogger.d('No token found, skipping refresh', 'BGToken');
        return;
      }
      
      // Получаем время истечения из exp в токене
      final exp = _getTokenExpiration(token);
      if (exp == null) {
        AppLogger.w('Cannot parse token expiration, refreshing anyway', 'BGToken');
        await _performTokenRefresh(apiService, storage);
        return;
      }
      
      // Текущее время в секундах
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final secondsRemaining = exp - now;
      
      // Если осталось менее 1 часа - обновляем
      const oneHourSeconds = 60 * 60;
      
      if (secondsRemaining < oneHourSeconds) {
        final hoursRemaining = secondsRemaining / 3600;
        AppLogger.i('🔄 [BG_TOKEN] Token expires in ${hoursRemaining.toStringAsFixed(1)} hours, refreshing...', 'BGToken');
        await _performTokenRefresh(apiService, storage);
      } else {
        final daysRemaining = secondsRemaining / (24 * 3600);
        AppLogger.d('Token is fresh (${daysRemaining.toStringAsFixed(1)} days remaining)', 'BGToken');
      }
    } catch (e) {
      AppLogger.e('Error checking token', 'BGToken', e);
    }
  }
  
  /// Выполнить обновление токена
  Future<void> _performTokenRefresh(
    ApiService apiService,
    StorageServiceExtended storage,
  ) async {
    if (_isRefreshing) {
      AppLogger.w('Token refresh already in progress', 'BGToken');
      return;
    }
    
    _isRefreshing = true;
    
    try {
      AppLogger.i('🔄 [BG_TOKEN] Starting token refresh...', 'BGToken');
      
      // Получаем device ID (не меняется)
      final deviceId = await storage.getDeviceId();
      if (deviceId == null) {
        AppLogger.e('❌ [BG_TOKEN] Device ID not found, cannot refresh', 'BGToken');
        _isRefreshing = false;
        return;
      }
      
      AppLogger.i('🔄 [BG_TOKEN] Using device_id: $deviceId', 'BGToken');
      
      // Получаем device token из хранилища
      final deviceToken = await storage.getDeviceToken();
      if (deviceToken == null) {
        AppLogger.e('❌ [BG_TOKEN] Device token not found, cannot refresh', 'BGToken');
        _isRefreshing = false;
        return;
      }
      
      // Получаем identifier (unique_id)
      final identifier = await storage.getUserId();
      if (identifier == null) {
        AppLogger.e('❌ [BG_TOKEN] User ID not found, cannot refresh', 'BGToken');
        _isRefreshing = false;
        return;
      }
      
      // Обновляем токен через endpoint
      final response = await apiService.refreshToken(
        identifier: identifier,
        deviceId: deviceId,
        deviceToken: deviceToken,
      );
      
      if (response['ok'] == true) {
        final newToken = response['access_token'] as String?;
        
        if (newToken != null) {
          // Сохраняем новый токен
          await storage.saveAuthToken(newToken);
          
          AppLogger.i('✅ [BG_TOKEN] Token refreshed successfully', 'BGToken');
          _isRefreshing = false;
          return;
        }
      }
      
      AppLogger.e('❌ [BG_TOKEN] Failed to refresh token: invalid response', 'BGToken');
      _isRefreshing = false;
    } catch (e) {
      AppLogger.e('❌ [BG_TOKEN] Error refreshing token', 'BGToken', e);
      _isRefreshing = false;
    }
  }
  
  /// Вызвать немедленное обновление токена (при получении token_expired от сервера)
  Future<void> refreshTokenNow({
    required ApiService apiService,
    required StorageServiceExtended storage,
  }) async {
    AppLogger.i('🔄 [BG_TOKEN] Immediate token refresh requested', 'BGToken');
    await _performTokenRefresh(apiService, storage);
  }
  
  /// Остановить сервис
  void dispose() {
    _refreshTimer?.cancel();
    AppLogger.i('🔄 [BG_TOKEN] Background token refresh service disposed', 'BGToken');
  }
}
