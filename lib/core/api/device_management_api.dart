import '../utils/logger.dart';
import 'api_core.dart';

/// API для управления устройствами
class DeviceManagementApi {
  static const String _tag = 'DeviceManagementApi';
  
  final ApiCore _apiCore;

  DeviceManagementApi({required ApiCore apiCore}) : _apiCore = apiCore;

  /// Зарегистрировать устройство
  Future<Map<String, dynamic>> registerDevice({
    required String deviceName,
    required String deviceType, // 'android', 'ios', 'web', 'windows'
    required String deviceToken,
  }) async {
    try {
      AppLogger.d('📱 Registering device: $deviceName ($deviceType)', _tag);

      final response = await _apiCore.post(
        path: '/devices/register',
        data: {
          'device_name': deviceName,
          'device_type': deviceType,
          'device_token': deviceToken,
        },
      );

      AppLogger.i('✅ Device registered: $deviceName', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error registering device: $e', _tag);
      rethrow;
    }
  }

  /// Обновить токен устройства
  Future<Map<String, dynamic>> refreshDevice({
    required String deviceToken,
  }) async {
    try {
      AppLogger.d('🔄 Refreshing device token', _tag);

      final response = await _apiCore.post(
        path: '/devices/refresh',
        data: {
          'device_token': deviceToken,
        },
      );

      AppLogger.i('✅ Device token refreshed', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error refreshing device token: $e', _tag);
      rethrow;
    }
  }

  /// Отозвать устройство (удалить)
  Future<Map<String, dynamic>> revokeDevice(String deviceId) async {
    try {
      AppLogger.d('🗑️ Revoking device: $deviceId', _tag);

      final response = await _apiCore.delete(
        path: '/devices/revoke/$deviceId',
      );

      AppLogger.i('✅ Device revoked: $deviceId', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error revoking device: $e', _tag);
      rethrow;
    }
  }

  /// Авторизовать устройство
  Future<Map<String, dynamic>> authorizeDevice({
    required String authCode,
    String? userId,
  }) async {
    try {

      final response = await _apiCore.post(
        path: '/devices/authorize',
        data: {
          'auth_code': authCode,
          if (userId != null) 'user_id': userId,
        },
      );

      AppLogger.i('✅ Device authorized', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error authorizing device: $e', _tag);
      rethrow;
    }
  }

  /// Получить список активных устройств пользователя
  Future<Map<String, dynamic>> getActiveDevices() async {
    try {
      AppLogger.d('📱 Getting active devices', _tag);
      
      final response = await _apiCore.get(
        path: '/devices/active',
      );

      AppLogger.i('✅ Got active devices', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error getting active devices: $e', _tag);
      rethrow;
    }
  }

  /// Отозвать все устройства кроме текущего
  Future<Map<String, dynamic>> revokeAllOtherDevices() async {
    try {
      AppLogger.d('🗑️ Revoking all other devices', _tag);
      
      final response = await _apiCore.post(
        path: '/sessions/revoke_all',
      );

      AppLogger.i('✅ Revoked other devices', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error revoking devices: $e', _tag);
      rethrow;
    }
  }
}
