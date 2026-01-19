import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/remote/api_service.dart';
import '../../data/models/chat_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/logger.dart';

/// Состояние списка чатов
class ChatsState {
  final List<ChatModel> chats;
  final bool isLoading;
  final String? error;

  ChatsState({
    this.chats = const [],
    this.isLoading = false,
    this.error,
  });

  ChatsState copyWith({
    List<ChatModel>? chats,
    bool? isLoading,
    String? error,
  }) {
    return ChatsState(
      chats: chats ?? this.chats,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Провайдер управления чатами
class ChatsNotifier extends StateNotifier<ChatsState> {
  final ApiService _apiService;

  ChatsNotifier(this._apiService) : super(ChatsState());

  /// Загрузить список чатов
  Future<void> loadChats() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final chatsResponse = await _apiService.listChats(1, 100);
      final chatsList = chatsResponse['chats'] as List<dynamic>? ?? [];
      final chats = chatsList
          .map((data) => ChatModel.fromJson(data as Map<String, dynamic>))
          .toList();

      // Сортируем по времени последнего сообщения
      chats.sort((a, b) {
        final aTime = a.lastMessage?.timestamp ?? a.createdAt;
        final bTime = b.lastMessage?.timestamp ?? b.createdAt;
        return bTime.compareTo(aTime);
      });

      state = state.copyWith(chats: chats, isLoading: false);
      AppLogger.i('Loaded ${chats.length} chats', 'Chat');
    } catch (e, stackTrace) {
      // ИСПРАВЛЕНИЕ: Улучшенная обработка сетевых ошибок
      if (e.toString().contains('404') || e.toString().contains('Not Found')) {
        AppLogger.i('No chats found (404)', 'Chat');
        state = state.copyWith(chats: [], isLoading: false, error: null);
      } else if (e.toString().contains('SocketException') || 
                 e.toString().contains('Connection') ||
                 e.toString().contains('HttpException')) {
        AppLogger.w('Network error while loading chats', 'Chat', e);
        state = state.copyWith(isLoading: false, error: 'Ошибка соединения. Проверьте интернет');
      } else if (e.toString().contains('TimeoutException') ||
                 e.toString().contains('timeout')) {
        AppLogger.w('Timeout while loading chats', 'Chat', e);
        state = state.copyWith(isLoading: false, error: 'Превышено время ожидания');
      } else if (e.toString().contains('401') || e.toString().contains('Unauthorized')) {
        AppLogger.e('Unauthorized error while loading chats', 'Chat', e);
        state = state.copyWith(isLoading: false, error: 'Требуется повторная авторизация');
      } else {
        AppLogger.e('Failed to load chats', 'Chat', e, stackTrace);
        state = state.copyWith(isLoading: false, error: 'Не удалось загрузить чаты');
      }
    }
  }

  /// Создать чат
  Future<ChatModel?> createChat({
    required String name,
    required String type,
  }) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final createdChat = await _apiService.createChat({'name': name, 'type': type});
      
      // Перезагружаем список чатов
      await loadChats();
      
      AppLogger.i('Chat created: ${createdChat.id}', 'Chat');
      
      // Находим созданный чат
      final chatId = createdChat.id.toString();
      
      // Если чатов нет, создаем заглушку
      if (state.chats.isEmpty) {
        final newChat = ChatModel(
          id: chatId,
          name: name,
          type: _parseChatType(type),
          ownerId: '', // Will be updated when chat data loads
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          unreadCount: 0,
        );
        state = state.copyWith(chats: [newChat], isLoading: false);
        return newChat;
      }
      
      try {
        return state.chats.firstWhere(
          (chat) => chat.id == chatId,
        );
      } catch (_) {
        // Если не нашли, вернем первый или создадим новый
        if (state.chats.isNotEmpty) {
          return state.chats.first;
        }
        
        final newChat = ChatModel(
          id: chatId,
          name: name,
          type: _parseChatType(type),
          ownerId: '', // Will be updated when chat data loads
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          unreadCount: 0,
        );
        state = state.copyWith(chats: [newChat], isLoading: false);
        return newChat;
      }
    } catch (e, stackTrace) {
      // ИСПРАВЛЕНИЕ: Улучшенная обработка ошибок
      String errorMessage = 'Не удалось создать чат';
      
      if (e.toString().contains('SocketException') || 
          e.toString().contains('Connection')) {
        errorMessage = 'Ошибка соединения';
        AppLogger.w('Network error while creating chat', 'Chat', e);
      } else {
        AppLogger.e('Failed to create chat', 'Chat', e, stackTrace);
      }
      
      state = state.copyWith(isLoading: false, error: errorMessage);
      return null;
    }
  }

  /// Обновить чат
  void updateChat(ChatModel chat) {
    final index = state.chats.indexWhere((c) => c.id == chat.id);
    if (index != -1) {
      final updatedChats = List<ChatModel>.from(state.chats);
      updatedChats[index] = chat;
      state = state.copyWith(chats: updatedChats);
    }
  }

  /// Обновить последнее сообщение чата
  void updateLastMessage(String chatId, dynamic message) {
    final index = state.chats.indexWhere((c) => c.id == chatId);
    if (index != -1) {
      final chat = state.chats[index];
      final updatedChat = chat.copyWith(
        lastMessage: message,
        updatedAt: DateTime.now(),
      );
      updateChat(updatedChat);
    }
  }

  /// Увеличить счетчик непрочитанных
  void incrementUnread(String chatId) {
    final index = state.chats.indexWhere((c) => c.id == chatId);
    if (index != -1) {
      final chat = state.chats[index];
      final updatedChat = chat.copyWith(
        unreadCount: chat.unreadCount + 1,
      );
      updateChat(updatedChat);
    }
  }

  /// Сбросить счетчик непрочитанных
  void resetUnread(String chatId) {
    final index = state.chats.indexWhere((c) => c.id == chatId);
    if (index != -1) {
      final chat = state.chats[index];
      if (chat.unreadCount > 0) {
        final updatedChat = chat.copyWith(unreadCount: 0);
        updateChat(updatedChat);
      }
    }
  }

  /// Удалить чат
  Future<bool> deleteChat(String chatId) async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      
      final chatIdInt = int.tryParse(chatId);
      if (chatIdInt == null) {
        throw Exception('Неверный ID чата');
      }
      
      await _apiService.deleteChat(chatIdInt);
      
      // Удаляем чат из списка
      final updatedChats = state.chats.where((c) => c.id != chatId).toList();
      state = state.copyWith(chats: updatedChats, isLoading: false);
      
      AppLogger.i('Chat deleted: $chatId', 'Chat');
      return true;
    } catch (e, stackTrace) {
      String errorMessage = 'Не удалось удалить чат';
      
      if (e.toString().contains('SocketException') || 
          e.toString().contains('Connection')) {
        errorMessage = 'Ошибка соединения';
        AppLogger.w('Network error while deleting chat', 'Chat', e);
      } else {
        AppLogger.e('Failed to delete chat', 'Chat', e, stackTrace);
      }
      
      state = state.copyWith(isLoading: false, error: errorMessage);
      return false;
    }
  }

  /// Удалить историю чата
  Future<bool> deleteChatHistory(String chatId) async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      
      final chatIdInt = int.tryParse(chatId);
      if (chatIdInt == null) {
        throw Exception('Неверный ID чата');
      }
      
      await _apiService.deleteChatHistory(chatIdInt);
      
      // Обновляем чат, очищая последнее сообщение
      final index = state.chats.indexWhere((c) => c.id == chatId);
      if (index != -1) {
        final chat = state.chats[index];
        final updatedChat = chat.copyWith(
          lastMessage: null,
          unreadCount: 0,
        );
        updateChat(updatedChat);
      }
      
      state = state.copyWith(isLoading: false);
      AppLogger.i('Chat history deleted: $chatId', 'Chat');
      return true;
    } catch (e, stackTrace) {
      String errorMessage = 'Не удалось удалить историю';
      
      if (e.toString().contains('SocketException') || 
          e.toString().contains('Connection')) {
        errorMessage = 'Ошибка соединения';
        AppLogger.w('Network error while deleting chat history', 'Chat', e);
      } else {
        AppLogger.e('Failed to delete chat history', 'Chat', e, stackTrace);
      }
      
      state = state.copyWith(isLoading: false, error: errorMessage);
      return false;
    }
  }
  
  /// Парсинг типа чата
  ChatType _parseChatType(String type) {
    switch (type.toLowerCase()) {
      case 'group':
        return ChatType.group;
      case 'channel':
        return ChatType.channel;
      case 'private':
      case 'chat':
      default:
        return ChatType.private;
    }
  }
}

/// Провайдер списка чатов
final chatsProvider = StateNotifierProvider<ChatsNotifier, ChatsState>((ref) {
  throw UnimplementedError('ChatsProvider not initialized');
});
