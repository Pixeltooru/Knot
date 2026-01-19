import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/logger.dart';
import 'user_status_provider.dart';

/// Provider для отслеживания текущего открытого чата
/// Используется для определения, нужно ли показывать уведомление
class CurrentChatNotifier extends StateNotifier<String?> {
  final Ref _ref;
  
  CurrentChatNotifier(this._ref) : super(null);
  
  /// Установить текущий открытый чат
  void setCurrentChat(String? chatId) {
    state = chatId;
    
    // ✅ НОВОЕ: Сохраняем в SharedPreferences для background service
    Future.microtask(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        if (chatId != null) {
          await prefs.setString('current_chat_id', chatId);
          AppLogger.d('✅ Current chat set: $chatId (saved to SharedPreferences)', 'CurrentChat');
        } else {
          await prefs.remove('current_chat_id');
          AppLogger.d('✅ Current chat cleared (removed from SharedPreferences)', 'CurrentChat');
        }
      } catch (e) {
        AppLogger.w('Failed to save current chat to SharedPreferences', 'CurrentChat', e);
      }
    });
    
    // Отправляем информацию о текущем чате на сервер
    try {
      final userStatusNotifier = _ref.read(userStatusProvider.notifier);
      userStatusNotifier.setCurrentChat(chatId);
      
      if (chatId != null) {
        AppLogger.d('Current chat set: $chatId (sent to server)', 'CurrentChat');
      } else {
        AppLogger.d('Current chat cleared (sent to server)', 'CurrentChat');
      }
    } catch (e) {
      AppLogger.w('Failed to send current chat to server', 'CurrentChat', e);
    }
  }
  
  /// Проверить, является ли чат текущим открытым
  bool isChatOpen(String chatId) {
    return state == chatId;
  }
}

/// Provider текущего открытого чата
final currentChatProvider = StateNotifierProvider<CurrentChatNotifier, String?>((ref) {
  return CurrentChatNotifier(ref);
});
