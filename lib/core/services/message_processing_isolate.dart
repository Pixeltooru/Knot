import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import '../../../core/utils/logger.dart';

/// Сервис для обработки сообщений в изолятах
/// Обеспечивает неблокирующую обработку шифрования/расшифровки
class MessageProcessingIsolate {
  static const String _tag = 'MessageProcessingIsolate';

  /// Очередь задач для обработки
  static final Map<String, Completer<Map<String, dynamic>>> _pendingTasks = {};

  /// Активные изоляты
  static final Map<String, Isolate> _activeIsolates = {};

  /// Таймаут обработки (секунды)
  static const int _processingTimeout = 30;

  /// ✅ НОВОЕ: Шифрование сообщения в изоляте
  static Future<Map<String, dynamic>> encryptMessageInIsolate({
    required String plaintext,
    required String chatId,
    required bool isGroup,
    required String senderId,
    required String recipientId,
    required String encryptionType,
    Map<String, dynamic>? encryptionKeys,
  }) async {
    final taskId = 'encrypt_${DateTime.now().millisecondsSinceEpoch}_$chatId';
    final isolateId = 'encrypt_$chatId';

    final completer = Completer<Map<String, dynamic>>();
    _pendingTasks[taskId] = completer;

    try {
      // Создаем ReceivePort для получения результата
      final receivePort = ReceivePort();

      // Запускаем изолят
      final isolate = await Isolate.spawn(
        _encryptMessageWorker,
        {
          'taskId': taskId,
          'sendPort': receivePort.sendPort,
          'plaintext': plaintext,
          'chatId': chatId,
          'isGroup': isGroup,
          'senderId': senderId,
          'recipientId': recipientId,
          'encryptionType': encryptionType,
          'encryptionKeys': encryptionKeys,
        },
      );

      _activeIsolates[isolateId] = isolate;

      // Ожидаем результат с таймаутом
      final result = await receivePort.first.timeout(
        const Duration(seconds: _processingTimeout),
        onTimeout: () {
          throw TimeoutException('Message encryption timeout');
        },
      );

      receivePort.close();

      if (result['success'] == true) {
        completer.complete(result);
      } else {
        completer.completeError(result['error'] ?? 'Encryption failed');
      }

    } catch (e) {
      completer.completeError(e);
    } finally {
      _activeIsolates.remove(isolateId);
      _pendingTasks.remove(taskId);
    }

    return completer.future;
  }

  /// ✅ НОВОЕ: Расшифровка сообщения в изоляте
  static Future<Map<String, dynamic>> decryptMessageInIsolate({
    required String encryptedPayload,
    required String chatId,
    required bool isGroup,
    required String senderId,
    required String encryptionType,
    Map<String, dynamic>? decryptionKeys,
  }) async {
    final taskId = 'decrypt_${DateTime.now().millisecondsSinceEpoch}_$chatId';
    final isolateId = 'decrypt_$chatId';

    final completer = Completer<Map<String, dynamic>>();
    _pendingTasks[taskId] = completer;

    try {
      final receivePort = ReceivePort();

      final isolate = await Isolate.spawn(
        _decryptMessageWorker,
        {
          'taskId': taskId,
          'sendPort': receivePort.sendPort,
          'encryptedPayload': encryptedPayload,
          'chatId': chatId,
          'isGroup': isGroup,
          'senderId': senderId,
          'encryptionType': encryptionType,
          'decryptionKeys': decryptionKeys,
        },
      );

      _activeIsolates[isolateId] = isolate;

      final result = await receivePort.first.timeout(
        const Duration(seconds: _processingTimeout),
        onTimeout: () {
          throw TimeoutException('Message decryption timeout');
        },
      );

      receivePort.close();

      if (result['success'] == true) {
        completer.complete(result);
      } else {
        completer.completeError(result['error'] ?? 'Decryption failed');
      }

    } catch (e) {
      completer.completeError(e);
    } finally {
      _activeIsolates.remove(isolateId);
      _pendingTasks.remove(taskId);
    }

    return completer.future;
  }

  /// ✅ НОВОЕ: Генерация ключей шифрования в изоляте
  static Future<Map<String, dynamic>> generateEncryptionKeysInIsolate({
    required String userId,
    required String algorithm,
  }) async {
    final taskId = 'generate_keys_${DateTime.now().millisecondsSinceEpoch}';
    final isolateId = 'generate_keys';

    final completer = Completer<Map<String, dynamic>>();
    _pendingTasks[taskId] = completer;

    try {
      final receivePort = ReceivePort();

      final isolate = await Isolate.spawn(
        _generateKeysWorker,
        {
          'taskId': taskId,
          'sendPort': receivePort.sendPort,
          'userId': userId,
          'algorithm': algorithm,
        },
      );

      _activeIsolates[isolateId] = isolate;

      final result = await receivePort.first.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Key generation timeout');
        },
      );

      receivePort.close();

      if (result['success'] == true) {
        completer.complete(result);
      } else {
        completer.completeError(result['error'] ?? 'Key generation failed');
      }

    } catch (e) {
      AppLogger.e('❌ Failed to generate keys in isolate', _tag, e);
      completer.completeError(e);
    } finally {
      _activeIsolates.remove(isolateId);
      _pendingTasks.remove(taskId);
    }

    return completer.future;
  }

  /// Очистка ресурсов
  static void dispose() {
    for (final isolate in _activeIsolates.values) {
      isolate.kill();
    }
    _activeIsolates.clear();
    _pendingTasks.clear();
    AppLogger.i('🗑️ MessageProcessingIsolate disposed', _tag);
  }
}

/// Worker функция для шифрования сообщений
void _encryptMessageWorker(Map<String, dynamic> params) {
  final sendPort = params['sendPort'] as SendPort;
  final taskId = params['taskId'] as String;

  try {
    final plaintext = params['plaintext'] as String;
    final encryptionType = params['encryptionType'] as String;

    // Имитируем шифрование (в реальности здесь будет логика шифрования)
    final encryptedContent = base64Encode(utf8.encode(plaintext));
    final secretKey = 'generated_secret_key_${DateTime.now().millisecondsSinceEpoch}';

    sendPort.send({
      'success': true,
      'taskId': taskId,
      'encryptedContent': encryptedContent,
      'secretKey': secretKey,
      'encryptionType': encryptionType,
    });

  } catch (e) {
    sendPort.send({
      'success': false,
      'taskId': taskId,
      'error': e.toString(),
    });
  }
}

/// Worker функция для расшифровки сообщений
void _decryptMessageWorker(Map<String, dynamic> params) {
  final sendPort = params['sendPort'] as SendPort;
  final taskId = params['taskId'] as String;

  try {
    final encryptedPayload = params['encryptedPayload'] as String;
    final encryptionType = params['encryptionType'] as String;

    // Имитируем расшифровку (в реальности здесь будет логика расшифровки)
    String decryptedContent;
    try {
      final decoded = base64Decode(encryptedPayload);
      decryptedContent = utf8.decode(decoded);
    } catch (e) {
      decryptedContent = '[Ошибка расшифровки]';
    }

    sendPort.send({
      'success': true,
      'taskId': taskId,
      'decryptedContent': decryptedContent,
      'encryptionType': encryptionType,
    });

  } catch (e) {
    sendPort.send({
      'success': false,
      'taskId': taskId,
      'error': e.toString(),
    });
  }
}

/// Worker функция для генерации ключей
void _generateKeysWorker(Map<String, dynamic> params) {
  final sendPort = params['sendPort'] as SendPort;
  final taskId = params['taskId'] as String;

  try {
    final userId = params['userId'] as String;
    final algorithm = params['algorithm'] as String;

    // Имитируем генерацию ключей (в реальности здесь будет криптография)
    final publicKey = 'public_key_${userId}_${DateTime.now().millisecondsSinceEpoch}';
    final privateKey = 'private_key_${userId}_${DateTime.now().millisecondsSinceEpoch}';

    sendPort.send({
      'success': true,
      'taskId': taskId,
      'publicKey': publicKey,
      'privateKey': privateKey,
      'algorithm': algorithm,
    });

  } catch (e) {
    sendPort.send({
      'success': false,
      'taskId': taskId,
      'error': e.toString(),
    });
  }
}