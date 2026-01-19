import '../../repositories/message_repository.dart';
import '../../entities/message_entity.dart';
import '../base_use_case.dart';

/// Параметры для отправки сообщения
class SendMessageParams {
  final String chatId;
  final String content;
  final String senderId;
  final bool isGroup;
  final String? replyToId;
  final String messageType;

  SendMessageParams({
    required this.chatId,
    required this.content,
    required this.senderId,
    this.isGroup = false,
    this.replyToId,
    this.messageType = 'text',
  });
}

/// Use Case для отправки сообщения
/// Инкапсулирует бизнес-логику отправки сообщения:
/// - Валидация
/// - Шифрование
/// - Отправка через протокол
/// - Сохранение в локальное хранилище
class SendMessageUseCase implements UseCase<MessageEntity, SendMessageParams> {
  final MessageRepository _repository;

  SendMessageUseCase(this._repository);

  @override
  Future<UseCaseResult<MessageEntity>> call(SendMessageParams params) async {
    try {
      // Валидация
      if (params.content.trim().isEmpty) {
        return UseCaseResult.failure('Сообщение не может быть пустым');
      }

      if (params.chatId == params.senderId) {
        return UseCaseResult.failure('Нельзя отправить сообщение самому себе');
      }

      // Отправка через репозиторий
      final message = await _repository.sendMessage(
        chatId: params.chatId,
        content: params.content,
        senderId: params.senderId,
        isGroup: params.isGroup,
        replyToId: params.replyToId,
        messageType: params.messageType,
      );

      return UseCaseResult.success(message);
    } catch (e) {
      return UseCaseResult.failure(e.toString());
    }
  }
}