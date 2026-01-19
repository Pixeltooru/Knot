import '../utils/logger.dart';
import 'api_core.dart';

/// API для управления сообщениями (редактирование, удаление, закрепление, реакции)
class MessageManagementApi {
  static const String _tag = 'MessageManagementApi';
  
  final ApiCore _apiCore;

  MessageManagementApi({required ApiCore apiCore}) : _apiCore = apiCore;

  /// Редактировать сообщение
  Future<Map<String, dynamic>> editMessage({
    required String messageId,
    required String content,
  }) async {
    try {
      AppLogger.d('✏️ Editing message: $messageId', _tag);
      
      final response = await _apiCore.post(
        path: '/messages/edit',
        data: {
          'message_id': messageId,
          'content': content,
        },
      );

      AppLogger.i('✅ Message edited: $messageId', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error editing message: $e', _tag);
      rethrow;
    }
  }

  /// Удалить сообщение
  Future<Map<String, dynamic>> deleteMessage(String messageId) async {
    try {
      AppLogger.d('🗑️ Deleting message: $messageId', _tag);
      
      final response = await _apiCore.delete(
        path: '/messages/delete',
        queryParameters: {'message_id': messageId},
      );

      AppLogger.i('✅ Message deleted: $messageId', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error deleting message: $e', _tag);
      rethrow;
    }
  }

  /// Закрепить сообщение
  Future<Map<String, dynamic>> pinMessage({
    required String messageId,
    required int chatId,
  }) async {
    try {
      AppLogger.d('📌 Pinning message: $messageId in chat $chatId', _tag);
      
      final response = await _apiCore.post(
        path: '/messages/pin',
        data: {
          'message_id': messageId,
          'chat_id': chatId,
        },
      );

      AppLogger.i('✅ Message pinned: $messageId', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error pinning message: $e', _tag);
      rethrow;
    }
  }

  /// Добавить реакцию на сообщение
  Future<Map<String, dynamic>> addReaction({
    required String messageId,
    required String emoji,
  }) async {
    try {
      AppLogger.d('😊 Adding reaction to message: $messageId', _tag);
      
      final response = await _apiCore.post(
        path: '/messages/react',
        data: {
          'message_id': messageId,
          'emoji': emoji,
        },
      );

      AppLogger.i('✅ Reaction added to message: $messageId', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error adding reaction: $e', _tag);
      rethrow;
    }
  }

  /// Удалить реакцию на сообщение
  Future<Map<String, dynamic>> removeReaction({
    required String messageId,
    required String emoji,
  }) async {
    try {
      AppLogger.d('😊 Removing reaction from message: $messageId', _tag);
      
      final response = await _apiCore.post(
        path: '/messages/react',
        data: {
          'message_id': messageId,
          'emoji': emoji,
          'remove': true,
        },
      );

      AppLogger.i('✅ Reaction removed from message: $messageId', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error removing reaction: $e', _tag);
      rethrow;
    }
  }
}
