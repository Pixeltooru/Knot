import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/services/deep_link_service.dart';
import '../../data/remote/api_service.dart';
import '../../core/utils/logger.dart';
import '../../core/di/service_locator.dart';

/// Provider для deep link сервиса
final deepLinkServiceProvider = Provider<DeepLinkService>((ref) {
  return DeepLinkService();
});

/// Provider для обработки приглашений
final inviteHandlerProvider = Provider<InviteHandler>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return InviteHandler(apiService);
});

/// Обработчик приглашений
class InviteHandler {
  final ApiService _apiService;

  InviteHandler(this._apiService);

  /// Присоединиться к группе по коду приглашения
  Future<InviteJoinResult> joinByInvite(String code) async {
    try {
      AppLogger.i('Joining group by invite code: $code', 'Invite');
      
      final response = await _apiService.joinByInviteCode(code);
      
      final chatId = response['chat_id']?.toString();
      final alreadyMember = response['already_member'] == true;
      
      if (chatId == null) {
        throw Exception('Invalid response: missing chat_id');
      }
      
      AppLogger.i('Successfully joined group: $chatId (already member: $alreadyMember)', 'Invite');
      
      return InviteJoinResult(
        success: true,
        chatId: chatId,
        alreadyMember: alreadyMember,
      );
    } catch (e, stackTrace) {
      AppLogger.e('Failed to join by invite', 'Invite', e, stackTrace);
      
      String errorMessage = 'Не удалось присоединиться к группе';
      if (e.toString().contains('404')) {
        errorMessage = 'Приглашение недействительно или истекло';
      } else if (e.toString().contains('403')) {
        errorMessage = 'Достигнут лимит участников';
      }
      
      return InviteJoinResult(
        success: false,
        error: errorMessage,
      );
    }
  }

  /// Получить информацию о приглашении
  Future<InviteInfo?> getInviteInfo(String code) async {
    try {
      final response = await _apiService.getInviteInfo(code);
      
      return InviteInfo(
        chatId: response['chat_id'],
        chatName: response['chat_name'],
        chatType: response['chat_type'],
        membersCount: response['members_count'],
        maxUses: response['max_uses'],
        currentUses: response['current_uses'],
        availableUses: response['available_uses'],
        expiresAt: response['expires_at'],
      );
    } catch (e, stackTrace) {
      AppLogger.e('Failed to get invite info', 'Invite', e, stackTrace);
      return null;
    }
  }

  /// Создать пригласительную ссылку
  Future<InviteCreateResult> createInvite({
    required int chatId,
    int ttlMinutes = 1440,
    int maxUses = 0,
  }) async {
    try {
      AppLogger.i('Creating invite link for chat $chatId', 'Invite');
      
      final response = await _apiService.createInviteLink(
        chatId: chatId,
        ttlMinutes: ttlMinutes,
        maxUses: maxUses,
      );
      
      final code = response['code'];
      final url = response['url'];
      
      if (code == null || url == null) {
        throw Exception('Invalid response: missing code or url');
      }
      
      AppLogger.i('Invite link created: $url', 'Invite');
      
      return InviteCreateResult(
        success: true,
        code: code,
        url: url,
        expiresIn: response['expires_in'],
        maxUses: response['max_uses'],
        expiresAt: response['expires_at'],
      );
    } catch (e, stackTrace) {
      AppLogger.e('Failed to create invite', 'Invite', e, stackTrace);
      
      String errorMessage = 'Не удалось создать приглашение';
      if (e.toString().contains('403')) {
        errorMessage = 'У вас нет прав для создания приглашений';
      }
      
      return InviteCreateResult(
        success: false,
        error: errorMessage,
      );
    }
  }
}

/// Результат присоединения по приглашению
class InviteJoinResult {
  final bool success;
  final String? chatId;
  final bool alreadyMember;
  final String? error;

  InviteJoinResult({
    required this.success,
    this.chatId,
    this.alreadyMember = false,
    this.error,
  });
}

/// Результат создания приглашения
class InviteCreateResult {
  final bool success;
  final String? code;
  final String? url;
  final int? expiresIn;
  final int? maxUses;
  final String? expiresAt;
  final String? error;

  InviteCreateResult({
    required this.success,
    this.code,
    this.url,
    this.expiresIn,
    this.maxUses,
    this.expiresAt,
    this.error,
  });
}

/// Информация о приглашении
class InviteInfo {
  final int chatId;
  final String chatName;
  final String chatType;
  final int membersCount;
  final int? maxUses;
  final int? currentUses;
  final int? availableUses;
  final String? expiresAt;

  InviteInfo({
    required this.chatId,
    required this.chatName,
    required this.chatType,
    required this.membersCount,
    this.maxUses,
    this.currentUses,
    this.availableUses,
    this.expiresAt,
  });
}
