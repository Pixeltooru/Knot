import 'dart:convert';
import 'package:pointycastle/export.dart';
import 'package:asn1lib/asn1lib.dart';
import '../../core/utils/logger.dart';
import '../../core/errors/app_exception.dart';

/// Сервис для работы с JWT токенами
class JwtService {
  static JwtService? _instance;
  RSAPublicKey? _serverPublicKey;
  String? _serverPublicKeyPem; // Сохраняем оригинальный PEM

  /// Singleton instance
  static JwtService get instance {
    _instance ??= JwtService._();
    return _instance!;
  }

  JwtService._();

  /// Получить публичный ключ сервера (для использования в TokenValidator)
  RSAPublicKey? get serverPublicKey => _serverPublicKey;

  /// Получить оригинальный PEM ключ сервера
  String? get serverPublicKeyPem => _serverPublicKeyPem;

  /// Проверить доступность публичного ключа
  bool get hasPublicKey => _serverPublicKey != null;

  /// Установить публичный ключ сервера напрямую (для тестирования)
  void setServerPublicKey(RSAPublicKey key) {
    _serverPublicKey = key;
    AppLogger.i('Server public key set directly', 'JWT');
  }

  /// Загрузить публичный ключ сервера из PEM
  void loadServerPublicKey(String pem) {
    try {
      // Сохраняем оригинальный PEM для использования в dart_jsonwebtoken
      _serverPublicKeyPem = pem;
      
      final key = pem
          .replaceAll('-----BEGIN PUBLIC KEY-----', '')
          .replaceAll('-----END PUBLIC KEY-----', '')
          .replaceAll('\n', '')
          .replaceAll('\r', '')
          .trim();
      
      final bytes = base64.decode(key);
      final asn1Parser = ASN1Parser(bytes);
      final topLevelSeq = asn1Parser.nextObject() as ASN1Sequence;
      
      // Извлекаем BIT STRING с публичным ключом
      final publicKeyBitString = topLevelSeq.elements[1] as ASN1BitString;
      final publicKeySeq = ASN1Parser(publicKeyBitString.contentBytes()).nextObject() as ASN1Sequence;
      
      final modulus = (publicKeySeq.elements[0] as ASN1Integer).valueAsBigInteger;
      final exponent = (publicKeySeq.elements[1] as ASN1Integer).valueAsBigInteger;
      
      _serverPublicKey = RSAPublicKey(modulus, exponent);
      AppLogger.i('Server public key loaded successfully', 'JWT');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load server public key', 'JWT', e, stackTrace);
      throw EncryptionException(
        message: 'Ошибка загрузки публичного ключа сервера',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Декодировать JWT токен без проверки подписи
  Map<String, dynamic>? decodeToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        AppLogger.w('Invalid JWT format', 'JWT');
        return null;
      }

      // Декодируем payload (вторая часть)
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to decode JWT', 'JWT', e, stackTrace);
      return null;
    }
  }

  /// Проверить JWT токен с помощью публичного ключа сервера
  bool verifyToken(String token) {
    if (_serverPublicKey == null) {
      AppLogger.w('Server public key not loaded', 'JWT');
      return false;
    }

    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        AppLogger.w('Invalid JWT format', 'JWT');
        return false;
      }

      // Проверяем audience
      final payload = decodeToken(token);
      if (payload?['aud'] != 'mvp_clients') {
        AppLogger.w('Invalid audience: ${payload?['aud']}', 'JWT');
        return false;
      }

      // Данные для проверки: header.payload
      final message = '${parts[0]}.${parts[1]}';
      final messageBytes = utf8.encode(message);

      // Подпись (третья часть)
      final signatureBase64 = base64Url.normalize(parts[2]);
      final signature = base64Url.decode(signatureBase64);

      // Проверяем подпись RSA-SHA512 (сервер использует RS512)
      // OID '0609608648016503040203' соответствует id-sha512
      final signer = RSASigner(SHA512Digest(), '0609608648016503040203');
      signer.init(false, PublicKeyParameter<RSAPublicKey>(_serverPublicKey!));
      
      final rsaSignature = RSASignature(signature);
      final isValid = signer.verifySignature(messageBytes, rsaSignature);

      if (isValid) {
        AppLogger.i('JWT signature verified successfully', 'JWT');
      } else {
        AppLogger.w('JWT signature verification failed', 'JWT');
      }

      return isValid;
    } catch (e, stackTrace) {
      AppLogger.e('JWT verification error', 'JWT', e, stackTrace);
      return false;
    }
  }

  /// Проверить срок действия токена
  bool isTokenExpired(String token) {
    final payload = decodeToken(token);
    if (payload == null) return true;

    final exp = payload['exp'] as int?;
    if (exp == null) return true;

    final expirationDate = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
    final now = DateTime.now();

    return now.isAfter(expirationDate);
  }

  /// Получить информацию из токена
  TokenInfo? getTokenInfo(String token) {
    final payload = decodeToken(token);
    if (payload == null) return null;

    try {
      return TokenInfo(
        subject: payload['sub'] as String?,
        issuer: payload['iss'] as String?,
        audience: payload['aud'] as String?,
        expiresAt: payload['exp'] != null 
            ? DateTime.fromMillisecondsSinceEpoch((payload['exp'] as int) * 1000)
            : null,
        issuedAt: payload['iat'] != null
            ? DateTime.fromMillisecondsSinceEpoch((payload['iat'] as int) * 1000)
            : null,
        uniqueId: payload['unique_id'] as String?,
      );
    } catch (e, stackTrace) {
      AppLogger.e('Failed to parse token info', 'JWT', e, stackTrace);
      return null;
    }
  }

  /// Проверить валидность токена (подпись + срок действия)
  bool isTokenValid(String token) {
    if (isTokenExpired(token)) {
      AppLogger.w('Token is expired', 'JWT');
      return false;
    }

    if (!verifyToken(token)) {
      AppLogger.w('Token signature is invalid', 'JWT');
      return false;
    }

    return true;
  }
}

/// Информация из JWT токена
class TokenInfo {
  final String? subject;
  final String? issuer;
  final String? audience;
  final DateTime? expiresAt;
  final DateTime? issuedAt;
  final String? uniqueId;

  TokenInfo({
    this.subject,
    this.issuer,
    this.audience,
    this.expiresAt,
    this.issuedAt,
    this.uniqueId,
  });

  @override
  String toString() {
    return 'TokenInfo(subject: $subject, issuer: $issuer, expires: $expiresAt, uniqueId: $uniqueId)';
  }
}
