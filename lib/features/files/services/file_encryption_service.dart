import 'dart:convert';
import 'dart:typed_data';
import 'package:pointycastle/export.dart';
import 'package:crypto/crypto.dart';

/// Сервис для шифрования файлов перед отправкой
/// Использует AES-256-GCM для шифрования файлов
class FileEncryptionService {
  static const int _keySize = 32; // AES-256 key size
  static const int _ivSize = 12; // GCM IV
  static const int _tagSize = 16; // GCM tag
  
  /// Шифрует файл с помощью AES-256-GCM
  /// Возвращает зашифрованные данные и метаданные
  Future<EncryptedFileResult> encryptFile({
    required Uint8List fileBytes,
    required String fileName,
    required String mimeType,
    Uint8List? customKey,
  }) async {
    try {
      
      // Генерируем случайный ключ если не предоставлен
      final key = customKey ?? _generateRandomBytes(_keySize);
      final iv = _generateRandomBytes(_ivSize);
      
      // Шифруем файл
      final (ciphertext, tag) = _encryptAesGcm(fileBytes, key, iv);
      
      // Создаем HMAC для проверки целостности
      final hmacKey = _generateRandomBytes(32);
      final hmac = _calculateHmac(Uint8List.fromList(ciphertext + tag), hmacKey);
      
      // Метаданные файла
      final metadata = FileMetadata(
        originalName: fileName,
        mimeType: mimeType,
        originalSize: fileBytes.length,
        encryptedSize: ciphertext.length,
        algorithm: 'AES-256-GCM',
        timestamp: DateTime.now().toUtc(),
      );
      
      final result = EncryptedFileResult(
        ciphertext: ciphertext,
        key: key,
        iv: iv,
        tag: tag,
        hmac: hmac,
        hmacKey: hmacKey,
        metadata: metadata,
      );
      
      return result;
      
    } catch (e) {
      rethrow;
    }
  }
  
  /// Расшифровывает файл
  Future<Uint8List> decryptFile({
    required Uint8List ciphertext,
    required Uint8List key,
    required Uint8List iv,
    required Uint8List tag,
    required Uint8List hmac,
    required Uint8List hmacKey,
  }) async {
    try {
      
      // Проверяем HMAC для целостности
      final expectedHmac = _calculateHmac(Uint8List.fromList(ciphertext + tag), hmacKey);
      if (!_constantTimeEquals(hmac, expectedHmac)) {
        throw Exception('HMAC verification failed - file may be corrupted');
      }
      
      // Расшифровываем файл
      final plaintext = _decryptAesGcm(ciphertext, key, iv, tag);
      
      return plaintext;
      
    } catch (e) {
      rethrow;
    }
  }
  
  /// Создает зашифрованный envelope для отправки
  Map<String, dynamic> createFileEnvelope(EncryptedFileResult encryptedFile) {
    return {
      'version': 1,
      'algorithm': 'AES-256-GCM',
      'ciphertext': base64Encode(encryptedFile.ciphertext),
      'iv': base64Encode(encryptedFile.iv),
      'tag': base64Encode(encryptedFile.tag),
      'hmac': base64Encode(encryptedFile.hmac),
      'metadata': encryptedFile.metadata.toJson(),
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    };
  }
  
  /// Парсит зашифрованный envelope
  EncryptedFileEnvelope parseFileEnvelope(Map<String, dynamic> envelope) {
    return EncryptedFileEnvelope(
      version: envelope['version'] ?? 1,
      algorithm: envelope['algorithm'] ?? 'AES-256-GCM',
      ciphertext: base64Decode(envelope['ciphertext']),
      iv: base64Decode(envelope['iv']),
      tag: base64Decode(envelope['tag']),
      hmac: base64Decode(envelope['hmac']),
      metadata: FileMetadata.fromJson(envelope['metadata']),
      timestamp: DateTime.parse(envelope['timestamp']),
    );
  }
  
  // ==================== ПРИВАТНЫЕ МЕТОДЫ ====================
  
  /// Генерирует случайные байты
  Uint8List _generateRandomBytes(int length) {
    final random = SecureRandom('Fortuna');
    final seed = Uint8List(32);
    for (int i = 0; i < 32; i++) {
      seed[i] = DateTime.now().millisecondsSinceEpoch & 0xFF;
    }
    random.seed(KeyParameter(seed));
    
    return random.nextBytes(length);
  }
  
  /// Шифрует данные с помощью AES-256-GCM
  (Uint8List, Uint8List) _encryptAesGcm(Uint8List plaintext, Uint8List key, Uint8List iv) {
    final cipher = GCMBlockCipher(AESEngine())
      ..init(true, AEADParameters(KeyParameter(key), _tagSize * 8, iv, Uint8List(0)));
    
    final output = Uint8List(plaintext.length + _tagSize);
    final len = cipher.processBytes(plaintext, 0, plaintext.length, output, 0);
    final finalLen = cipher.doFinal(output, len);
    final totalLen = len + finalLen;
    
    final ciphertext = output.sublist(0, totalLen - _tagSize);
    final tag = output.sublist(totalLen - _tagSize, totalLen);
    
    return (ciphertext, tag);
  }
  
  /// Расшифровывает данные с помощью AES-256-GCM
  Uint8List _decryptAesGcm(Uint8List ciphertext, Uint8List key, Uint8List iv, Uint8List tag) {
    final cipher = GCMBlockCipher(AESEngine())
      ..init(false, AEADParameters(KeyParameter(key), _tagSize * 8, iv, Uint8List(0)));
    
    final input = Uint8List.fromList(ciphertext + tag);
    final output = Uint8List(ciphertext.length);
    
    final len = cipher.processBytes(input, 0, input.length, output, 0);
    cipher.doFinal(output, len);
    
    return output;
  }
  
  /// Вычисляет HMAC-SHA256
  Uint8List _calculateHmac(Uint8List data, Uint8List key) {
    final hmac = Hmac(sha256, key);
    final digest = hmac.convert(data);
    return Uint8List.fromList(digest.bytes);
  }
  
  /// Сравнение в постоянном времени для защиты от timing атак
  bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    
    int result = 0;
    for (int i = 0; i < a.length; i++) {
      result |= a[i] ^ b[i];
    }
    
    return result == 0;
  }
}

/// Результат шифрования файла
class EncryptedFileResult {
  final Uint8List ciphertext;
  final Uint8List key;
  final Uint8List iv;
  final Uint8List tag;
  final Uint8List hmac;
  final Uint8List hmacKey;
  final FileMetadata metadata;
  
  EncryptedFileResult({
    required this.ciphertext,
    required this.key,
    required this.iv,
    required this.tag,
    required this.hmac,
    required this.hmacKey,
    required this.metadata,
  });
}

/// Зашифрованный envelope файла
class EncryptedFileEnvelope {
  final int version;
  final String algorithm;
  final Uint8List ciphertext;
  final Uint8List iv;
  final Uint8List tag;
  final Uint8List hmac;
  final FileMetadata metadata;
  final DateTime timestamp;
  
  EncryptedFileEnvelope({
    required this.version,
    required this.algorithm,
    required this.ciphertext,
    required this.iv,
    required this.tag,
    required this.hmac,
    required this.metadata,
    required this.timestamp,
  });
}

/// Метаданные файла
class FileMetadata {
  final String originalName;
  final String mimeType;
  final int originalSize;
  final int encryptedSize;
  final String algorithm;
  final DateTime timestamp;
  
  FileMetadata({
    required this.originalName,
    required this.mimeType,
    required this.originalSize,
    required this.encryptedSize,
    required this.algorithm,
    required this.timestamp,
  });
  
  Map<String, dynamic> toJson() => {
    'original_name': originalName,
    'mime_type': mimeType,
    'original_size': originalSize,
    'encrypted_size': encryptedSize,
    'algorithm': algorithm,
    'timestamp': timestamp.toIso8601String(),
  };
  
  factory FileMetadata.fromJson(Map<String, dynamic> json) => FileMetadata(
    originalName: json['original_name'],
    mimeType: json['mime_type'],
    originalSize: json['original_size'],
    encryptedSize: json['encrypted_size'],
    algorithm: json['algorithm'],
    timestamp: DateTime.parse(json['timestamp']),
  );
}