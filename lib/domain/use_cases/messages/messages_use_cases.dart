/// Экспорт всех Use Cases для работы с сообщениями
/// 
/// Использование:
/// ```dart
/// import 'package:mvp/domain/use_cases/messages/messages_use_cases.dart';
/// 
/// final sendMessage = SendMessageUseCase(repository);
/// final result = await sendMessage(SendMessageParams(...));
/// ```
library;

export 'send_message_use_case.dart';
export 'get_messages_use_case.dart';
export 'message_status_use_case.dart';