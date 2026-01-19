import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter/foundation.dart';
import 'logger.dart';
import '../../domain/services/jwt_service.dart';

/// Валидатор JWT токенов с поддержкой RS512 и полной проверкой Payload
class TokenValidator {
  static const String _logTag = 'TokenValidator';

  // Константы соответствуют вашему серверу
  static const String _expectedIss = 'pixeltoo.ru';
  static const String _expectedAud = 'mvp_clients';

  /// Получает PEM ключ из сервиса
  static String? _getServerPublicKeyPem() => JwtService.instance.serverPublicKeyPem;

  /// Основной метод: Полная валидация (Подпись + Срок действия + Нагрузка)
  static bool validateJWTForAuth(String? token, {String? context}) {
    if (token == null || token.isEmpty) {
      _logError('Token is null or empty', context);
      return false;
    }

    try {
      final publicKeyPem = _getServerPublicKeyPem();

      // Если ключа нет, проверяем только структуру и логику (fallback)
      if (publicKeyPem == null || publicKeyPem.isEmpty) {
        AppLogger.w(
          '⚠️ [TOKEN_VALIDATOR] Server public key not available, using basic validation',
          _logTag,
        );
        return _validateWithoutSignature(token, context);
      }

      // 1. Верификация подписи и стандартных полей (exp, iss, aud)
      // Библиотека сама определит алгоритм RS512 из хедера
      final jwt = JWT.verify(
        token,
        RSAPublicKey(publicKeyPem),
        issuer: _expectedIss,
        audience: Audience([_expectedAud]),
      );

      // 2. Проверка внутренних полей (jti, sub, device_id)
      return _validateCustomPayload(jwt.payload, context);

    } on JWTExpiredException {
      _logError('Token expired', context);
    } on JWTInvalidException catch (e) {
      _logError('Invalid signature or format: ${e.message}', context);
    } on JWTNotActiveException {
      _logError('Token not active yet', context);
    } on JWTException catch (e) {
      _logError('JWT verify error: ${e.message}', context);
    } catch (e) {
      _logError('General validation error: $e', context);
    }
    return false;
  }

  /// Проверка специфичных полей payload (sub, jti, и др.)
  static bool _validateCustomPayload(dynamic payloadData, String? context) {
    if (payloadData is! Map<String, dynamic>) {
      _logError('Payload is not a valid Map', context);
      return false;
    }

    // Обязательные поля согласно вашей структуре
    final sub = payloadData['sub']?.toString();
    final jti = payloadData['jti']?.toString();

    if (sub == null || sub.isEmpty) {
      _logError('Missing sub (subject)', context);
      return false;
    }

    if (jti == null || jti.isEmpty) {
      _logError('Missing jti (unique token ID)', context);
      return false;
    }

    // Поля, которые желательно иметь (логируем предупреждение)
    if (payloadData['device_id'] == null) {
      AppLogger.w('⚠️ [TOKEN_VALIDATOR] device_id is missing in payload', _logTag);
    }

    if (kDebugMode) {
      final ctx = context != null ? ' for $context' : '';
      AppLogger.d('✅ [TOKEN_VALIDATOR] JWT fully validated$ctx', _logTag);
    }
    return true;
  }

  /// Валидация без проверки подписи (когда нет публичного ключа)
  static bool _validateWithoutSignature(String token, String? context) {
    try {
      final jwt = JWT.decode(token);
      final payload = jwt.payload as Map<String, dynamic>;

      // Проверка срока действия (exp)
      final exp = payload['exp'] as int?;
      if (exp != null) {
        final expDate = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
        if (DateTime.now().isAfter(expDate)) {
          _logError('Token expired (decoded check)', context);
          return false;
        }
      }

      // Проверка issuer
      if (payload['iss'] != _expectedIss) {
        _logError('Invalid issuer: ${payload['iss']}', context);
        return false;
      }

      // Проверка audience (может быть строкой или списком)
      final aud = payload['aud'];
      final bool audValid = (aud is String && aud == _expectedAud) ||
                           (aud is List && aud.contains(_expectedAud));
      
      if (!audValid) {
        _logError('Invalid audience: $aud', context);
        return false;
      }

      return _validateCustomPayload(payload, context);
    } catch (e) {
      _logError('Decode-only validation failed: $e', context);
      return false;
    }
  }

  /// Утилита: Проверка, не просрочен ли токен (без верификации подписи)
  static bool isTokenExpired(String? token) {
    if (token == null || token.isEmpty) return true;
    try {
      final jwt = JWT.decode(token);
      final exp = jwt.payload['exp'] as int?;
      if (exp == null) return true;
      return DateTime.now().isAfter(DateTime.fromMillisecondsSinceEpoch(exp * 1000));
    } catch (_) {
      return true;
    }
  }

  /// Утилита: Получение информации о токене в удобном объекте
  static TokenInfo? getTokenInfo(String? token) {
    if (token == null || token.isEmpty) return null;
    try {
      final jwt = JWT.decode(token);
      final p = jwt.payload as Map<String, dynamic>;
      
      return TokenInfo(
        subject: p['sub']?.toString(),
        issuer: p['iss']?.toString(),
        audience: p['aud']?.toString(),
        expiresAt: p['exp'] != null 
            ? DateTime.fromMillisecondsSinceEpoch((p['exp'] as int) * 1000) 
            : null,
        issuedAt: p['iat'] != null 
            ? DateTime.fromMillisecondsSinceEpoch((p['iat'] as int) * 1000) 
            : null,
        uniqueId: p['unique_id']?.toString(),
        deviceId: p['device_id']?.toString(),
        jti: p['jti']?.toString(),
      );
    } catch (e) {
      AppLogger.e('Failed to parse TokenInfo: $e', _logTag);
      return null;
    }
  }

  static void _logError(String message, String? context) {
    final ctx = context != null ? ' [$context]' : '';
    AppLogger.e('❌ [TOKEN_VALIDATOR]$ctx $message', _logTag);
  }
}

/// Модель данных для удобного доступа к полям токена в UI или логике
class TokenInfo {
  final String? subject;
  final String? issuer;
  final String? audience;
  final DateTime? expiresAt;
  final DateTime? issuedAt;
  final String? uniqueId;
  final String? deviceId;
  final String? jti;

  TokenInfo({
    this.subject,
    this.issuer,
    this.audience,
    this.expiresAt,
    this.issuedAt,
    this.uniqueId,
    this.deviceId,
    this.jti,
  });

  @override
  String toString() => 'TokenInfo(sub: $subject, exp: $expiresAt, jti: $jti)';
}