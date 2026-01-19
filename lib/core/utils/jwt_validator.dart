import 'dart:convert';
import '../utils/logger.dart';

/// Утилита для валидации JWT токенов на клиенте
class JwtValidator {
  /// Проверяет что строка является валидным JWT токеном
  static bool isValidJwt(String? token) {
    if (token == null || token.isEmpty) {
      AppLogger.w('❌ [JWT] Token is null or empty', 'JWT');
      return false;
    }

    // JWT должен состоять из 3 частей, разделенных точками
    final parts = token.split('.');
    if (parts.length != 3) {
      AppLogger.w('❌ [JWT] Invalid JWT format: expected 3 parts, got ${parts.length}', 'JWT');
      return false;
    }

    try {
      // Проверяем что header можно декодировать
      final header = _decodeBase64Url(parts[0]);
      final headerJson = jsonDecode(header);
      
      if (headerJson['alg'] == null || headerJson['typ'] == null) {
        AppLogger.w('❌ [JWT] Invalid header: missing alg or typ', 'JWT');
        return false;
      }

      // Проверяем что payload можно декодировать
      final payload = _decodeBase64Url(parts[1]);
      final payloadJson = jsonDecode(payload);
      
      if (payloadJson['sub'] == null || payloadJson['exp'] == null) {
        AppLogger.w('❌ [JWT] Invalid payload: missing sub or exp', 'JWT');
        return false;
      }

      // Проверяем что токен не истек
      final exp = payloadJson['exp'] as int;
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      if (exp < now) {
        AppLogger.w('❌ [JWT] Token expired: exp=$exp, now=$now', 'JWT');
        return false;
      }

      AppLogger.d('✅ [JWT] Token validation passed: sub=${payloadJson['sub']}, exp=$exp', 'JWT');
      return true;

    } catch (e) {
      AppLogger.w('❌ [JWT] Token validation failed: $e', 'JWT');
      return false;
    }
  }

  /// Извлекает информацию из JWT токена без проверки подписи
  static Map<String, dynamic>? getTokenInfo(String? token) {
    if (!isValidJwt(token)) {
      return null;
    }

    try {
      final parts = token!.split('.');
      final header = _decodeBase64Url(parts[0]);
      final payload = _decodeBase64Url(parts[1]);
      
      return {
        'header': jsonDecode(header),
        'payload': jsonDecode(payload),
        'signature_length': parts[2].length,
      };
    } catch (e) {
      AppLogger.w('❌ [JWT] Failed to extract token info: $e', 'JWT');
      return null;
    }
  }

  /// Декодирует Base64URL строку
  static String _decodeBase64Url(String str) {
    // Добавляем padding если нужно
    String normalized = str.replaceAll('-', '+').replaceAll('_', '/');
    
    switch (normalized.length % 4) {
      case 2:
        normalized += '==';
        break;
      case 3:
        normalized += '=';
        break;
    }
    
    return utf8.decode(base64Decode(normalized));
  }

  /// Логирует детальную информацию о токене для диагностики
  static void logTokenDetails(String? token, String context) {
    if (token == null || token.isEmpty) {
      AppLogger.w('❌ [$context] No token provided', 'JWT');
      return;
    }

    final info = getTokenInfo(token);
    if (info == null) {
      AppLogger.w('❌ [$context] Invalid token format', 'JWT');
      return;
    }

    final header = info['header'] as Map<String, dynamic>;
    final payload = info['payload'] as Map<String, dynamic>;
    
    AppLogger.i('🔍 [$context] JWT Token Details:', 'JWT');
    AppLogger.i('  Algorithm: ${header['alg']}', 'JWT');
    AppLogger.i('  Type: ${header['typ']}', 'JWT');
    AppLogger.i('  Subject: ${payload['sub']}', 'JWT');
    AppLogger.i('  Issuer: ${payload['iss']}', 'JWT');
    AppLogger.i('  Audience: ${payload['aud']}', 'JWT');
    AppLogger.i('  Expires: ${DateTime.fromMillisecondsSinceEpoch((payload['exp'] as int) * 1000)}', 'JWT');
    AppLogger.i('  Issued: ${DateTime.fromMillisecondsSinceEpoch((payload['iat'] as int) * 1000)}', 'JWT');
    AppLogger.i('  JTI: ${payload['jti']}', 'JWT');
    AppLogger.i('  Token Length: ${token.length}', 'JWT');
    AppLogger.i('  Signature Length: ${info['signature_length']}', 'JWT');
  }
}