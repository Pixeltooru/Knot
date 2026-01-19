import '../base_use_case.dart';
import '../../entities/message_entity.dart';
import '../../repositories/message_repository.dart';

/// Параметры для обновления статуса сообщения
class UpdateMessageStatusParams {
  final String messageId;
  final MessageEntityStatus status;

  const UpdateMessageStatusParams({
    required this.messageId,
    required this.status,
  });
}

/// Use Case для обновления статуса сообщения
/// 
/// Отвечает за:
/// - Обновление статуса (отправлено, доставлено, прочитано)
/// - Валидацию переходов статусов
class UpdateMessageStatusUseCase implements UseCase<void, UpdateMessageStatusParams> {
  final MessageRepository _repository;

  UpdateMessageStatusUseCase(this._repository);

  @override
  Future<UseCaseResult<void>> call(UpdateMessageStatusParams params) async {
    if (params.messageId.isEmpty) {
      return UseCaseResult.failure('Message ID не может быть пустым');
    }

    // Валидация перехода статуса
    final currentMessage = await _repository.getMessageById(params.messageId);
    if (currentMessage != null) {
      if (!_isValidStatusTransition(currentMessage.status, params.status)) {
        return UseCaseResult.failure(
          'Недопустимый переход статуса: ${currentMessage.status} -> ${params.status}'
        );
      }
    }

    try {
      await _repository.updateMessageStatus(
        messageId: params.messageId,
        status: params.status,
      );
      
      return UseCaseResult.success(null);
    } catch (e) {
      return UseCaseResult.failure('Ошибка обновления статуса: $e');
    }
  }

  /// Проверка допустимости перехода статуса
  bool _isValidStatusTransition(MessageEntityStatus from, MessageEntityStatus to) {
    // Допустимые переходы:
    // sending -> sent, failed
    // sent -> delivered, failed
    // delivered -> read
    // failed -> sending (повторная отправка)
    
    switch (from) {
      case MessageEntityStatus.sending:
        return to == MessageEntityStatus.sent || to == MessageEntityStatus.failed;
      case MessageEntityStatus.sent:
        return to == MessageEntityStatus.delivered || to == MessageEntityStatus.failed;
      case MessageEntityStatus.delivered:
        return to == MessageEntityStatus.read;
      case MessageEntityStatus.failed:
        return to == MessageEntityStatus.sending;
      case MessageEntityStatus.read:
        return false; // Финальный статус
    }
  }
}

/// Параметры для отметки сообщений как прочитанных
class MarkAsReadParams {
  final String chatId;
  final List<String> messageIds;

  const MarkAsReadParams({
    required this.chatId,
    required this.messageIds,
  });
}

/// Use Case для отметки сообщений как прочитанных
class MarkMessagesAsReadUseCase implements UseCase<void, MarkAsReadParams> {
  final MessageRepository _repository;

  MarkMessagesAsReadUseCase(this._repository);

  @override
  Future<UseCaseResult<void>> call(MarkAsReadParams params) async {
    if (params.chatId.isEmpty) {
      return UseCaseResult.failure('Chat ID не может быть пустым');
    }
    
    if (params.messageIds.isEmpty) {
      return UseCaseResult.success(null); // Нечего отмечать
    }

    try {
      await _repository.markAsRead(
        chatId: params.chatId,
        messageIds: params.messageIds,
      );
      
      return UseCaseResult.success(null);
    } catch (e) {
      return UseCaseResult.failure('Ошибка отметки прочитанных: $e');
    }
  }
}

/// Use Case для получения количества непрочитанных сообщений
class GetUnreadCountUseCase implements UseCase<int, String> {
  final MessageRepository _repository;

  GetUnreadCountUseCase(this._repository);

  @override
  Future<UseCaseResult<int>> call(String chatId) async {
    if (chatId.isEmpty) {
      return UseCaseResult.failure('Chat ID не может быть пустым');
    }

    try {
      final count = await _repository.getUnreadCount(chatId);
      return UseCaseResult.success(count);
    } catch (e) {
      return UseCaseResult.failure('Ошибка получения количества непрочитанных: $e');
    }
  }
}

/// Use Case для удаления сообщения
class DeleteMessageUseCase implements UseCase<void, String> {
  final MessageRepository _repository;

  DeleteMessageUseCase(this._repository);

  @override
  Future<UseCaseResult<void>> call(String messageId) async {
    if (messageId.isEmpty) {
      return UseCaseResult.failure('Message ID не может быть пустым');
    }

    try {
      await _repository.deleteMessage(messageId);
      return UseCaseResult.success(null);
    } catch (e) {
      return UseCaseResult.failure('Ошибка удаления сообщения: $e');
    }
  }
}

/// Use Case для очистки истории чата
class ClearChatHistoryUseCase implements UseCase<void, String> {
  final MessageRepository _repository;

  ClearChatHistoryUseCase(this._repository);

  @override
  Future<UseCaseResult<void>> call(String chatId) async {
    if (chatId.isEmpty) {
      return UseCaseResult.failure('Chat ID не может быть пустым');
    }

    try {
      await _repository.clearChatHistory(chatId);
      return UseCaseResult.success(null);
    } catch (e) {
      return UseCaseResult.failure('Ошибка очистки истории: $e');
    }
  }
}