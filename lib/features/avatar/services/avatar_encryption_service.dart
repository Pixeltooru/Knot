import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:pointycastle/export.dart';
import '../../../core/utils/logger.dart';

/// Сервис для шифрования и расшифровки аватаров с использованием AES-256
class AvatarEncryptionService {
  static const String _tag = 'AvatarEncryption';
  
  // Генерируем секретный ключ для шифрования аватаров (уникальный для каждого пользователя)
  late final Uint8List _secretKey;
  
  AvatarEncryptionService() {
    _generateSecretKey();
  }
  
  /// Генерация секретного 256-битного ключа
  void _generateSecretKey() {
    final random = Random.secure();
    _secretKey = Uint8List.fromList(
      List.generate(32, (_) => random.nextInt(256))
    );
    AppLogger.d('🔑 Secret key generated for avatar encryption', _tag);
  }
  
  /// Получить секретный ключ в base64
  String getSecretKeyBase64() {
    return base64Encode(_secretKey);
  }
  
  /// Загрузить секретный ключ из base64
  void loadSecretKey(String base64Key) {
    try {
      final decoded = base64Decode(base64Key);
      if (decoded.length != 32) {
        throw Exception('Invalid key length: ${decoded.length}');
      }
      _secretKey.setAll(0, decoded);
      AppLogger.d('🔑 Secret key loaded', _tag);
    } catch (e) {
      AppLogger.e('Failed to load secret key', _tag, e);
      _generateSecretKey(); // Генерируем новый если не удалось загрузить
    }
  }
  
  /// Шифрование изображения аватара
  Future<Map<String, String>> encryptAvatar(Uint8List imageData) async {
    try {
      
      // Генерируем случайный IV (Initialization Vector) 
      final iv = _generateRandomBytes(16);
      
      // Инициализируем AES шифр в режиме CBC
      final cipher = BlockCipher('AES/CBC')
        ..init(
          true, // true = encrypt
          ParametersWithIV(
            KeyParameter(_secretKey),
            iv,
          ),
        );
      
      // Добавляем PKCS7 паддинг
      final paddedData = _addPKCS7Padding(imageData);
      
      // Шифруем данные блоками
      final encryptedData = Uint8List(paddedData.length);
      for (var offset = 0; offset < paddedData.length; offset += 16) {
        cipher.processBlock(paddedData, offset, encryptedData, offset);
      }
      
      // Создаем HMAC для проверки целостности
      final hmac = _calculateHMAC(encryptedData, iv);

      return {
        'encrypted_data': base64Encode(encryptedData),
        'iv': base64Encode(iv),
        'hmac': base64Encode(hmac),
        'algorithm': 'AES-256-CBC',
      };
    } catch (e) {
      AppLogger.e('Failed to encrypt avatar', _tag, e);
      rethrow;
    }
  }
  
  /// Расшифровка изображения аватара
  Future<Uint8List> decryptAvatar(Map<String, dynamic> encryptedData) async {
    try {
      
      // Извлекаем компоненты
      final encrypted = base64Decode(encryptedData['encrypted_data'] as String);
      final iv = base64Decode(encryptedData['iv'] as String);
      final hmac = base64Decode(encryptedData['hmac'] as String);
      
      // Проверяем HMAC
      final calculatedHmac = _calculateHMAC(encrypted, iv);
      if (!_constantTimeEquals(hmac, calculatedHmac)) {
        throw Exception('HMAC verification failed - data may be corrupted');
      }
      
      // Инициализируем AES шифр для расшифровки
      final cipher = BlockCipher('AES/CBC')
        ..init(
          false, // false = decrypt
          ParametersWithIV(
            KeyParameter(_secretKey),
            iv,
          ),
        );
      
      // Расшифровываем данные
      final decryptedData = Uint8List(encrypted.length);
      for (var offset = 0; offset < encrypted.length; offset += 16) {
        cipher.processBlock(encrypted, offset, decryptedData, offset);
      }
      
      // Удаляем PKCS7 паддинг
      final unpaddedData = _removePKCS7Padding(decryptedData);

      return unpaddedData;
    } catch (e) {
      AppLogger.e('Failed to decrypt avatar', _tag, e);
      rethrow;
    }
  }
  
  /// Генерация случайных байтов
  Uint8List _generateRandomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List.generate(length, (_) => random.nextInt(256))
    );
  }
  
  /// Добавление PKCS7 паддинга
  Uint8List _addPKCS7Padding(Uint8List data) {
    final blockSize = 16;
    final paddingLength = blockSize - (data.length % blockSize);
    final paddedData = Uint8List(data.length + paddingLength);
    
    paddedData.setAll(0, data);
    for (int i = data.length; i < paddedData.length; i++) {
      paddedData[i] = paddingLength;
    }
    
    return paddedData;
  }
  
  /// Удаление PKCS7 паддинга
  Uint8List _removePKCS7Padding(Uint8List data) {
    if (data.isEmpty) return data;
    
    final paddingLength = data[data.length - 1];
    if (paddingLength > 16 || paddingLength > data.length) {
      throw Exception('Invalid padding');
    }
    
    // Проверяем корректность паддинга
    for (int i = data.length - paddingLength; i < data.length; i++) {
      if (data[i] != paddingLength) {
        throw Exception('Invalid padding');
      }
    }
    
    return Uint8List.sublistView(data, 0, data.length - paddingLength);
  }
  
  /// Вычисление HMAC-SHA256
  Uint8List _calculateHMAC(Uint8List data, Uint8List iv) {
    final hmac = HMac(SHA256Digest(), 64)
      ..init(KeyParameter(_secretKey));
    
    // HMAC(secret_key, iv || encrypted_data)
    hmac.update(iv, 0, iv.length);
    hmac.update(data, 0, data.length);
    
    final output = Uint8List(32);
    hmac.doFinal(output, 0);
    
    return output;
  }
  
  /// Постоянное временное сравнение для предотвращения timing атак
  bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    
    var result = 0;
    for (int i = 0; i < a.length; i++) {
      result |= a[i] ^ b[i];
    }
    
    return result == 0;
  }
}
