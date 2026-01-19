import 'dart:math' as math;
import '../utils/logger.dart';
import '../../domain/services/storage_service.dart';

/// Утилита для диагностики проблем с токенами
class TokenDiagnostics {
  static const String _tag = 'TokenDiag';
  
  /// Проверить все токены в системе
  static Future<void> diagnoseTokens() async {
    AppLogger.i('🔍 [TOKEN_DIAG] Starting token diagnostics...', _tag);
    
    try {
      final storage = StorageServiceExtended();
      
      // Проверяем auth token
      final authToken = await storage.getAuthToken();
      if (authToken != null) {
        final isJwtFormat = authToken.contains('.') && authToken.split('.').length == 3;
        AppLogger.i(
          '🔑 [TOKEN_DIAG] Auth token: ${authToken.substring(0, math.min(20, authToken.length))}... '
          '(length: ${authToken.length}, isJWT: $isJwtFormat)',
          _tag
        );
        
        if (!isJwtFormat) {
          AppLogger.e('❌ [TOKEN_DIAG] AUTH TOKEN IS NOT JWT FORMAT!', _tag);
        }
      } else {
        AppLogger.w('⚠️ [TOKEN_DIAG] No auth token found', _tag);
      }
      
      // Проверяем device token
      final deviceToken = await storage.getDeviceToken();
      if (deviceToken != null) {
        final isJwtFormat = deviceToken.contains('.') && deviceToken.split('.').length == 3;
        AppLogger.i(
          '📱 [TOKEN_DIAG] Device token: ${deviceToken.substring(0, math.min(20, deviceToken.length))}... '
          '(length: ${deviceToken.length}, isJWT: $isJwtFormat)',
          _tag
        );
        
        if (isJwtFormat) {
          AppLogger.w('⚠️ [TOKEN_DIAG] Device token looks like JWT (should be simple token)', _tag);
        }
      } else {
        AppLogger.w('⚠️ [TOKEN_DIAG] No device token found', _tag);
      }
      
      // Проверяем refresh token
      final refreshToken = await storage.getRefreshToken();
      if (refreshToken != null) {
        final isJwtFormat = refreshToken.contains('.') && refreshToken.split('.').length == 3;
        AppLogger.i(
          '🔄 [TOKEN_DIAG] Refresh token: ${refreshToken.substring(0, math.min(20, refreshToken.length))}... '
          '(length: ${refreshToken.length}, isJWT: $isJwtFormat)',
          _tag
        );
      } else {
        AppLogger.w('⚠️ [TOKEN_DIAG] No refresh token found', _tag);
      }
      
      // Проверяем сравнение токенов
      if (authToken != null && deviceToken != null) {
        if (authToken == deviceToken) {
          AppLogger.e('❌ [TOKEN_DIAG] CRITICAL: Auth token equals device token! This is the problem!', _tag);
        } else {
          AppLogger.i('✅ [TOKEN_DIAG] Auth token and device token are different (good)', _tag);
        }
      }
      
    } catch (e, stackTrace) {
      AppLogger.e('❌ [TOKEN_DIAG] Error during diagnostics', _tag, e, stackTrace);
    }
    
    AppLogger.i('🔍 [TOKEN_DIAG] Token diagnostics completed', _tag);
  }
  
  /// Проверить конкретный токен
  static void analyzeToken(String token, String tokenName) {
    final isJwtFormat = token.contains('.') && token.split('.').length == 3;
    
    AppLogger.i(
      '🔍 [TOKEN_DIAG] $tokenName: ${token.substring(0, math.min(20, token.length))}... '
      '(length: ${token.length}, isJWT: $isJwtFormat)',
      _tag
    );
    
    if (tokenName.toLowerCase().contains('auth') && !isJwtFormat) {
      AppLogger.e('❌ [TOKEN_DIAG] $tokenName should be JWT but is not!', _tag);
    }
    
    if (tokenName.toLowerCase().contains('device') && isJwtFormat) {
      AppLogger.w('⚠️ [TOKEN_DIAG] $tokenName looks like JWT but should be simple token', _tag);
    }
  }

  /// Валидировать JWT токен
  static bool validateJWT(String token) {
    try {
      // Проверяем базовый формат JWT (3 части разделенные точками)
      final parts = token.split('.');
      if (parts.length != 3) {
        AppLogger.w('❌ [TOKEN_DIAG] Invalid JWT format: expected 3 parts, got ${parts.length}', _tag);
        return false;
      }

      // Проверяем что части не пустые
      if (parts.any((part) => part.isEmpty)) {
        AppLogger.w('❌ [TOKEN_DIAG] Invalid JWT format: empty parts found', _tag);
        return false;
      }

      // Проверяем базовую длину (JWT должен быть достаточно длинным)
      if (token.length < 50) {
        AppLogger.w('❌ [TOKEN_DIAG] JWT too short: ${token.length} characters', _tag);
        return false;
      }

      AppLogger.d('✅ [TOKEN_DIAG] JWT format validation passed', _tag);
      return true;
    } catch (e) {
      AppLogger.e('❌ [TOKEN_DIAG] JWT validation error', _tag, e);
      return false;
    }
  }
}