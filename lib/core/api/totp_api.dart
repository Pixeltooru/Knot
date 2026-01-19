import '../utils/logger.dart';
import 'api_core.dart';

/// API для работы с двухфакторной аутентификацией (2FA)
class TOTPApi {
  static const String _tag = 'TOTPApi';
  
  final ApiCore _apiCore;

  TOTPApi({required ApiCore apiCore}) : _apiCore = apiCore;

  /// Настроить 2FA для пользователя
  Future<Map<String, dynamic>> setupTOTP() async {
    try {
      
      final response = await _apiCore.post(
        path: '/2fa/setup',
      );

      AppLogger.i('✅ TOTP setup initiated', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error setting up TOTP: $e', _tag);
      rethrow;
    }
  }

  /// Проверить и активировать 2FA
  Future<Map<String, dynamic>> verifyAndEnableTOTP(String token) async {
    try {
      
      final response = await _apiCore.post(
        path: '/2fa/verify',
        data: {
          'token': token,
        },
      );

      AppLogger.i('✅ TOTP enabled', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error enabling TOTP: $e', _tag);
      rethrow;
    }
  }

  /// Отключить 2FA
  Future<Map<String, dynamic>> disableTOTP({String? token, String? backupCode}) async {
    try {
      
      final data = <String, dynamic>{};
      if (token != null) {
        data['token'] = token;
      }
      if (backupCode != null) {
        data['backup_code'] = backupCode;
      }
      
      final response = await _apiCore.post(
        path: '/2fa/disable',
        data: data,
      );

      AppLogger.i('✅ TOTP disabled', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error disabling TOTP: $e', _tag);
      rethrow;
    }
  }

  /// Проверить TOTP токен
  Future<Map<String, dynamic>> verifyTOTPToken(String token) async {
    try {
      
      final response = await _apiCore.post(
        path: '/2fa/verify_token',
        data: {
          'token': token,
        },
      );

      AppLogger.i('✅ TOTP token verified', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error verifying TOTP token: $e', _tag);
      rethrow;
    }
  }

  /// Получить статус 2FA
  Future<Map<String, dynamic>> getTOTPStatus() async {
    try {
      
      final response = await _apiCore.get(
        path: '/2fa/status',
      );

      AppLogger.i('✅ TOTP status retrieved', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error getting TOTP status: $e', _tag);
      rethrow;
    }
  }

  /// Сгенерировать новые резервные коды
  Future<Map<String, dynamic>> regenerateBackupCodes() async {
    try {
      
      final response = await _apiCore.post(
        path: '/2fa/backup_codes/regenerate',
      );

      AppLogger.i('✅ Backup codes regenerated', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error regenerating backup codes: $e', _tag);
      rethrow;
    }
  }
}