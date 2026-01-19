import '../base_use_case.dart';
import '../../entities/message_entity.dart';
import '../../repositories/message_repository.dart';

/// Параметры для получения сообщений
class GetMessagesParams {
  final String chatId;
  final int page;
  final int limit;
  final bool isGroup;

  const GetMessagesParams({
    required this.chatId,
    this.page = 1,
    this.limit = 50,
    this.isGroup = false,
  });
}

/// Use Case для получения списка сообщений с пагинацией
/// 
/// Отвечает за:
/// - Загрузку сообщений из репозитория
/// - Пагинацию (по умолчанию 50 сообщений)
/// - Валидацию параметров
class GetMessagesUseCase implements UseCase<List<MessageEntity>, GetMessagesParams> {
  final MessageRepository _repository;

  GetMessagesUseCase(this._repository);

  @override
  Future<UseCaseResult<List<MessageEntity>>> call(GetMessagesParams params) async {
    // Валидация
    if (params.chatId.isEmpty) {
      return UseCaseResult.failure('Chat ID не может быть пустым');
    }
    
    if (params.page < 1) {
      return UseCaseResult.failure('Номер страницы должен быть >= 1');
    }
    
    if (params.limit < 1 || params.limit > 100) {
      return UseCaseResult.failure('Лимит должен быть от 1 до 100');
    }

    try {
      final messages = await _repository.getMessages(
        chatId: params.chatId,
        page: params.page,
        limit: params.limit,
        isGroup: params.isGroup,
      );
      
      return UseCaseResult.success(messages);
    } catch (e) {
      return UseCaseResult.failure('Ошибка загрузки сообщений: $e');
    }
  }
}

/// Use Case для получения последнего сообщения в чате
class GetLastMessageUseCase implements UseCase<MessageEntity?, String> {
  final MessageRepository _repository;

  GetLastMessageUseCase(this._repository);

  @override
  Future<UseCaseResult<MessageEntity?>> call(String chatId) async {
    if (chatId.isEmpty) {
      return UseCaseResult.failure('Chat ID не может быть пустым');
    }

    try {
      final message = await _repository.getLastMessage(chatId);
      return UseCaseResult.success(message);
    } catch (e) {
      return UseCaseResult.failure('Ошибка получения последнего сообщения: $e');
    }
  }
}

/// Use Case для поиска сообщений
class SearchMessagesUseCase implements UseCase<List<MessageEntity>, SearchMessagesParams> {
  final MessageRepository _repository;

  SearchMessagesUseCase(this._repository);

  @override
  Future<UseCaseResult<List<MessageEntity>>> call(SearchMessagesParams params) async {
    if (params.query.isEmpty) {
      return UseCaseResult.failure('Поисковый запрос не может быть пустым');
    }
    
    if (params.query.length < 2) {
      return UseCaseResult.failure('Минимальная длина запроса - 2 символа');
    }

    try {
      final messages = await _repository.searchMessages(
        query: params.query,
        chatId: params.chatId,
        limit: params.limit,
      );
      
      return UseCaseResult.success(messages);
    } catch (e) {
      return UseCaseResult.failure('Ошибка поиска: $e');
    }
  }
}

/// Параметры для поиска сообщений
class SearchMessagesParams {
  final String query;
  final String? chatId;
  final int limit;

  const SearchMessagesParams({
    required this.query,
    this.chatId,
    this.limit = 50,
  });
}