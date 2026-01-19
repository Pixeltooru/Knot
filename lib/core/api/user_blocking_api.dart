import '../utils/logger.dart';
import 'api_core.dart';

/// API для управления блокировкой пользователей
class UserBlockingApi {
  static const String _tag = 'UserBlockingApi';
  
  final ApiCore _apiCore;

  UserBlockingApi({required ApiCore apiCore}) : _apiCore = apiCore;

  /// Заблокировать пользователя
  Future<Map<String, dynamic>> blockUser(String uniqueId) async {
    try {
      AppLogger.d('🚫 Blocking user: $uniqueId', _tag);
      
      final response = await _apiCore.post(
        path: '/users/block',
        data: {'unique_id': uniqueId},
      );

      AppLogger.i('✅ User blocked: $uniqueId', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error blocking user: $e', _tag);
      rethrow;
    }
  }

  /// Разблокировать пользователя
  Future<Map<String, dynamic>> unblockUser(String uniqueId) async {
    try {
      AppLogger.d('✅ Unblocking user: $uniqueId', _tag);
      
      final response = await _apiCore.post(
        path: '/users/unblock',
        data: {'unique_id': uniqueId},
      );

      AppLogger.i('✅ User unblocked: $uniqueId', _tag);
      return response as Map<String, dynamic>;
    } catch (e) {
      AppLogger.e('Error unblocking user: $e', _tag);
      rethrow;
    }
  }

  /// Получить список заблокированных пользователей
  Future<List<String>> getBlockedUsers() async {
    try {
      AppLogger.d('📋 Fetching blocked users list', _tag);
      
      final response = await _apiCore.get(path: '/users/blocked');

      if (response is List) {
        final blockedUsers = List<String>.from(response);
        AppLogger.i('✅ Fetched ${blockedUsers.length} blocked users', _tag);
        return blockedUsers;
      } else if (response is Map) {
        final data = response as Map<String, dynamic>;
        if (data.containsKey('blocked_users')) {
          final blockedUsers = (data['blocked_users'] as List).cast<String>();
          AppLogger.i('✅ Fetched ${blockedUsers.length} blocked users', _tag);
          return blockedUsers;
        }
      }

      return [];
    } catch (e) {
      AppLogger.e('Error fetching blocked users: $e', _tag);
      rethrow;
    }
  }
}
