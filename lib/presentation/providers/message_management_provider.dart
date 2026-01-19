import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_manager.dart';
import '../../core/utils/logger.dart';

/// Провайдер для управления сообщениями (редактирование, удаление, реакции)
class MessageManagementNotifier extends StateNotifier<Map<String, dynamic>> {
  MessageManagementNotifier() : super({
    'isLoading': false,
    'error': null,
    'lastAction': null,
  });

  /// Редактировать сообщение
  Future<bool> editMessage({
    required String messageId,
    required String content,
  }) async {
    try {
      state = {...state, 'isLoading': true, 'error': null};

      await apiManager.messageManagementApi.editMessage(
        messageId: messageId,
        content: content,
      );

      state = {
        ...state,
        'isLoading': false,
        'lastAction': 'edited',
      };

      AppLogger.i('Message edited: $messageId', 'MessageManagement');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to edit message: $messageId', 'MessageManagement', e, stackTrace);
      state = {...state, 'isLoading': false, 'error': e.toString()};
      return false;
    }
  }

  /// Удалить сообщение
  Future<bool> deleteMessage(String messageId) async {
    try {
      state = {...state, 'isLoading': true, 'error': null};

      await apiManager.messageManagementApi.deleteMessage(messageId);

      state = {
        ...state,
        'isLoading': false,
        'lastAction': 'deleted',
      };

      AppLogger.i('Message deleted: $messageId', 'MessageManagement');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to delete message: $messageId', 'MessageManagement', e, stackTrace);
      state = {...state, 'isLoading': false, 'error': e.toString()};
      return false;
    }
  }

  /// Закрепить сообщение
  Future<bool> pinMessage({
    required String messageId,
    required int chatId,
  }) async {
    try {
      state = {...state, 'isLoading': true, 'error': null};

      await apiManager.messageManagementApi.pinMessage(
        messageId: messageId,
        chatId: chatId,
      );

      state = {
        ...state,
        'isLoading': false,
        'lastAction': 'pinned',
      };

      AppLogger.i('Message pinned: $messageId', 'MessageManagement');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to pin message: $messageId', 'MessageManagement', e, stackTrace);
      state = {...state, 'isLoading': false, 'error': e.toString()};
      return false;
    }
  }

  /// Добавить реакцию на сообщение
  Future<bool> addReaction({
    required String messageId,
    required String emoji,
  }) async {
    try {
      state = {...state, 'isLoading': true, 'error': null};

      await apiManager.messageManagementApi.addReaction(
        messageId: messageId,
        emoji: emoji,
      );

      state = {
        ...state,
        'isLoading': false,
        'lastAction': 'reaction_added',
      };

      AppLogger.i('Reaction added to message: $messageId', 'MessageManagement');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to add reaction: $messageId', 'MessageManagement', e, stackTrace);
      state = {...state, 'isLoading': false, 'error': e.toString()};
      return false;
    }
  }

  /// Удалить реакцию на сообщение
  Future<bool> removeReaction({
    required String messageId,
    required String emoji,
  }) async {
    try {
      state = {...state, 'isLoading': true, 'error': null};

      await apiManager.messageManagementApi.removeReaction(
        messageId: messageId,
        emoji: emoji,
      );

      state = {
        ...state,
        'isLoading': false,
        'lastAction': 'reaction_removed',
      };

      AppLogger.i('Reaction removed from message: $messageId', 'MessageManagement');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to remove reaction: $messageId', 'MessageManagement', e, stackTrace);
      state = {...state, 'isLoading': false, 'error': e.toString()};
      return false;
    }
  }

  /// Очистить ошибку
  void clearError() {
    state = {...state, 'error': null};
  }
}

final messageManagementProvider =
    StateNotifierProvider<MessageManagementNotifier, Map<String, dynamic>>((ref) {
  return MessageManagementNotifier();
});
