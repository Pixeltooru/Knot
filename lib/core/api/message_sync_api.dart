import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import '../utils/logger.dart';

/// API для синхронизации операций над сообщениями через Socket.IO
/// Используется для редактирования, удаления, закрепления, реакций
class MessageSyncApi {
  static const String _tag = 'MessageSyncApi';
  
  final socket_io.Socket _socket;
  final Map<String, Completer<Map<String, dynamic>>> _pendingOperations = {};

  MessageSyncApi({required socket_io.Socket socket}) : _socket = socket {
    _startListening();
  }

  void _startListening() {
    _socket.on('message_operation_response', (data) {
      try {
        if (data is Map<String, dynamic>) {
          _handleResponse(data);
        }
      } catch (e) {
        AppLogger.e('Error processing Socket.IO message: $e', _tag);
      }
    });
  }

  void _handleResponse(Map<String, dynamic> data) {
    final operationId = data['operation_id'] as String?;
    if (operationId != null && _pendingOperations.containsKey(operationId)) {
      final completer = _pendingOperations.remove(operationId);
      completer?.complete(data);
    }
  }

  /// Редактировать сообщение через Socket.IO
  Future<Map<String, dynamic>> editMessage({
    required String messageId,
    required String content,
    int? chatId,
    String? targetUserId,
  }) async {
    try {
      AppLogger.d('✏️ Editing message via Socket.IO: $messageId', _tag);
      
      final operationId = 'op_edit_${DateTime.now().millisecondsSinceEpoch}';
      final completer = Completer<Map<String, dynamic>>();
      _pendingOperations[operationId] = completer;

      final request = {
        'type': 'message_edit',
        'operation_id': operationId,
        'message_id': messageId,
        'content': content,
        if (chatId != null) 'chat_id': chatId,
        if (targetUserId != null) 'target_user_id': targetUserId,
      };

      _socket.emit('message_edit', request);

      // Ждем ответа с таймаутом
      final response = await completer.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          _pendingOperations.remove(operationId);
          throw TimeoutException('Message edit operation timed out');
        },
      );

      if (response['status'] == 'accepted') {
        AppLogger.i('✅ Message edited: $messageId', _tag);
      }
      return response;
    } catch (e) {
      AppLogger.e('Error editing message: $e', _tag);
      rethrow;
    }
  }

  /// Удалить сообщение через Socket.IO
  Future<Map<String, dynamic>> deleteMessage({
    required String messageId,
    int? chatId,
    String? targetUserId,
  }) async {
    try {
      AppLogger.d('🗑️ Deleting message via Socket.IO: $messageId', _tag);
      
      final operationId = 'op_delete_${DateTime.now().millisecondsSinceEpoch}';
      final completer = Completer<Map<String, dynamic>>();
      _pendingOperations[operationId] = completer;

      final request = {
        'type': 'message_delete',
        'operation_id': operationId,
        'message_id': messageId,
        if (chatId != null) 'chat_id': chatId,
        if (targetUserId != null) 'target_user_id': targetUserId,
      };

      _socket.emit('message_delete', request);

      final response = await completer.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          _pendingOperations.remove(operationId);
          throw TimeoutException('Message delete operation timed out');
        },
      );

      if (response['status'] == 'accepted') {
        AppLogger.i('✅ Message deleted: $messageId', _tag);
      }
      return response;
    } catch (e) {
      AppLogger.e('Error deleting message: $e', _tag);
      rethrow;
    }
  }

  /// Закрепить сообщение в чате через Socket.IO
  Future<Map<String, dynamic>> pinMessage({
    required String messageId,
    required int chatId,
    bool pin = true,
  }) async {
    try {
      AppLogger.d('📌 Pinning message via Socket.IO: $messageId', _tag);
      
      final operationId = 'op_pin_${DateTime.now().millisecondsSinceEpoch}';
      final completer = Completer<Map<String, dynamic>>();
      _pendingOperations[operationId] = completer;

      final request = {
        'type': 'message_pin',
        'operation_id': operationId,
        'message_id': messageId,
        'chat_id': chatId,
        'pin': pin,
      };

      _socket.emit('message_pin', request);

      final response = await completer.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          _pendingOperations.remove(operationId);
          throw TimeoutException('Message pin operation timed out');
        },
      );

      if (response['status'] == 'accepted') {
        AppLogger.i('✅ Message ${pin ? 'pinned' : 'unpinned'}: $messageId', _tag);
      }
      return response;
    } catch (e) {
      AppLogger.e('Error pinning message: $e', _tag);
      rethrow;
    }
  }

  /// Добавить/удалить реакцию на сообщение через Socket.IO
  Future<Map<String, dynamic>> reactToMessage({
    required String messageId,
    required String emoji,
    int? chatId,
    String? targetUserId,
    bool remove = false,
  }) async {
    try {
      AppLogger.d('😊 Adding reaction via Socket.IO: $emoji to $messageId', _tag);
      
      final operationId = 'op_react_${DateTime.now().millisecondsSinceEpoch}';
      final completer = Completer<Map<String, dynamic>>();
      _pendingOperations[operationId] = completer;

      final request = {
        'type': 'message_react',
        'operation_id': operationId,
        'message_id': messageId,
        'emoji': emoji,
        'remove': remove,
        if (chatId != null) 'chat_id': chatId,
        if (targetUserId != null) 'target_user_id': targetUserId,
      };

      _socket.emit('message_react', request);

      final response = await completer.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          _pendingOperations.remove(operationId);
          throw TimeoutException('Message react operation timed out');
        },
      );

      if (response['status'] == 'accepted') {
        AppLogger.i('✅ Reaction ${remove ? 'removed' : 'added'}: $emoji', _tag);
      }
      return response;
    } catch (e) {
      AppLogger.e('Error reacting to message: $e', _tag);
      rethrow;
    }
  }

  void dispose() {
    _pendingOperations.clear();
  }
}
