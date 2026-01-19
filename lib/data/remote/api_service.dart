import 'dart:convert';
import 'package:dio/dio.dart';
import '../models/user.dart';
import '../models/chat.dart';
import '../models/message.dart';
import '../../core/utils/logger.dart';
import '../../config_fallback.dart';

export '../models/user.dart';
export '../models/chat.dart';
export '../models/message.dart';

/// Простой API сервис без Retrofit
/// Используется прямой Dio для всех запросов
class ApiService {
  final Dio _dio;

  ApiService(this._dio);
  
  // Expose dio instance for header manipulation
  Dio get dio => _dio;

  // ==================== AUTH ====================
  Future<Map<String, dynamic>> register(Map<String, dynamic> body) async {
    // КРИТИЧНО: Отправляем регистрацию БЕЗ Authorization header!
    final response = await _dio.post(
      '/register',
      data: body,
      options: Options(
        headers: {'Authorization': null}, // Явно удаляем Authorization header
      ),
    );
    return response.data;
  }

  Future<Map<String, dynamic>> login(Map<String, dynamic> body) async {
    // КРИТИЧНО: Отправляем логин БЕЗ Authorization header!
    // Удаляем старый токен из headers чтобы не конфликтовал с новым
    try {
      final response = await _dio.post(
        '/login',
        data: body,
        options: Options(
          headers: {'Authorization': null}, // Явно удаляем Authorization header
        ),
      );
      return response.data;
    } on DioException catch (e) {
      // ✅ Fallback логика: при handshake ошибках переключаемся на следующий сервер
      if (e.type == DioExceptionType.unknown) {
        AppLogger.w('🔄 [FALLBACK] Switching to next server due to handshake error', 'ApiService');
        ConfigFallback.switchToNextServer();
        // Повторяем запрос с новым сервером
        _dio.options.baseUrl = ConfigFallback.httpBase;
        final response = await _dio.post(
          '/login',
          data: body,
          options: Options(
            headers: {'Authorization': null},
          ),
        );
        return response.data;
      }
      rethrow;
    }
  }

  /// ✅ НОВОЕ: Обновить токен используя device_id и device_token
  /// Используется при истечении токена в фоне
  Future<Map<String, dynamic>> refreshToken({
    required String identifier,
    required String deviceId,
    required String deviceToken,
  }) async {
    final response = await _dio.post(
      '/token/refresh',
      data: {
        'identifier': identifier,
        'device_id': deviceId,
        'device_token': deviceToken,
      },
      options: Options(
        headers: {'Authorization': null}, // Явно удаляем Authorization header
      ),
    );
    return response.data;
  }

  Future<Map<String, dynamic>> getPublicKey() async {
    final response = await _dio.get('/public_key');
    return response.data;
  }

  Future<Map<String, dynamic>> getEncryptionPublicKey() async {
    final response = await _dio.get('/encryption_public_key');
    return response.data;
  }

  // ==================== USER PROFILE ====================
  Future<User> getProfile() async {
    final response = await _dio.get('/profile');
    if (response.data == null) {
      throw Exception('Profile data is null');
    }
    return User.fromJson(response.data);
  }

  Future<User> updateProfile(Map<String, dynamic> body) async {
    final response = await _dio.put('/profile', data: body);
    return User.fromJson(response.data);
  }

  // ==================== E2E KEYS ====================
  Future<Map<String, dynamic>> getE2EPublicKey(String userId) async {
    final response = await _dio.get('/e2e/public_key', queryParameters: {'user_id': userId});
    return response.data;
  }

  Future<Map<String, dynamic>> uploadE2EPublicKey(Map<String, dynamic> body) async {
    final response = await _dio.post('/e2e/public_key', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> getE2ESecretKey() async {
    final response = await _dio.get('/e2e/secret_key');
    return response.data;
  }

  Future<Map<String, dynamic>> uploadE2ESecretKey(Map<String, dynamic> body) async {
    final response = await _dio.post('/e2e/secret_key', data: body);
    return response.data;
  }

  // ==================== CONTACTS & SUBSCRIPTIONS ====================
  Future<List<User>> getContacts() async {
    final response = await _dio.get('/contacts');

    if (response.data == null) {
      AppLogger.w('Contacts API returned null data', 'API');
      return [];
    }

    // Обработка разных форматов ответа от сервера
    if (response.data is List) {
      return (response.data as List).map((e) => User.fromJson(e)).toList();
    } else if (response.data is Map) {
      // Если сервер вернул Map, пытаемся извлечь список
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('contacts')) {
        return (data['contacts'] as List).map((e) => User.fromJson(e)).toList();
      } else if (data.containsKey('data')) {
        return (data['data'] as List).map((e) => User.fromJson(e)).toList();
      }
      // Если нет контактов, возвращаем пустой список
      return [];
    }
    return [];
  }

  Future<Map<String, dynamic>> getCsrfToken() async {
    final response = await _dio.get('/csrf_token');
    return response.data;
  }

  Future<Map<String, dynamic>> subscribe(Map<String, dynamic> body) async {
    // Используем правильный эндпоинт /subscribe с CSRF токеном
    // ВАЖНО: Принудительно конвертируем все значения в правильные типы
    final requestData = {
      'target_id': body['target_id'].toString(), // Явно строка
      'secret': body['secret'] == true,
      'csrf_token': body['csrf_token'].toString(),
    };
    
    AppLogger.d('Subscribe request data: $requestData', 'API');
    
    // КРИТИЧНО: Используем jsonEncode для ручной сериализации
    // Это гарантирует что target_id останется строкой
    final jsonString = jsonEncode(requestData);
    AppLogger.d('Subscribe JSON string: $jsonString', 'API');
    
    final response = await _dio.post(
      '/subscribe',
      data: jsonString,
      options: Options(
        contentType: 'application/json; charset=utf-8',
      ),
    );
    return response.data;
  }

  Future<Map<String, dynamic>> confirmSubscribe(Map<String, dynamic> body) async {
    AppLogger.d('confirmSubscribe input body: $body', 'API');
    
    // Получаем CSRF токен если его нет в body
    String? csrfToken = body['csrf_token'] as String?;
    if (csrfToken == null) {
      final csrfResponse = await getCsrfToken();
      csrfToken = csrfResponse['csrf_token'] as String?;
    }
    
    // Преобразуем user_id в target_id для совместимости с API
    final userId = body['user_id'] ?? body['target_id'];
    AppLogger.d('confirmSubscribe extracted userId: $userId (type: ${userId.runtimeType})', 'API');
    
    final requestData = {
      'target_id': userId.toString(),
      'csrf_token': csrfToken ?? '',
    };
    
    AppLogger.d('Confirm subscribe request data: $requestData', 'API');
    
    final response = await _dio.post(
      '/confirm_subscribe',
      data: requestData,
    );
    return response.data;
  }

  Future<Map<String, dynamic>> rejectSubscribe(Map<String, dynamic> body) async {
    AppLogger.d('rejectSubscribe input body: $body', 'API');
    
    // Получаем CSRF токен если его нет в body
    String? csrfToken = body['csrf_token'] as String?;
    if (csrfToken == null) {
      final csrfResponse = await getCsrfToken();
      csrfToken = csrfResponse['csrf_token'] as String?;
    }
    
    // Преобразуем user_id в target_id для совместимости с API
    final userId = body['user_id'] ?? body['target_id'];
    AppLogger.d('rejectSubscribe extracted userId: $userId (type: ${userId.runtimeType})', 'API');
    
    final requestData = {
      'target_id': userId.toString(),
      'csrf_token': csrfToken ?? '',
    };
    
    AppLogger.d('Reject subscribe request data: $requestData', 'API');
    
    final response = await _dio.post(
      '/reject_subscribe',
      data: requestData,
    );
    return response.data;
  }

  Future<Map<String, dynamic>> unsubscribe(Map<String, dynamic> body) async {
    final response = await _dio.post('/unsubscribe', data: body);
    return response.data;
  }

  Future<List<Map<String, dynamic>>> getSubscriptionRequests() async {
    final response = await _dio.get('/subscription_requests');

    if (response.data == null) {
      AppLogger.w('Subscription requests API returned null data', 'API');
      return [];
    }

    AppLogger.d('Raw subscription requests response: ${response.data}', 'API');

    if (response.data is Map && response.data['requests'] != null) {
      final requests = (response.data['requests'] as List).cast<Map<String, dynamic>>();
      if (requests.isNotEmpty) {
        AppLogger.d('First subscription request: ${requests.first}', 'API');
      }
      return requests;
    }
    return [];
  }

  // ==================== USER STATUS ====================
  Future<List<UserStatus>> getUserStatuses(List<String> userIds) async {
    final response = await _dio.get('/statuses', queryParameters: {'user_ids': userIds});
    return (response.data as List).map((e) => UserStatus.fromJson(e)).toList();
  }

  Future<Map<String, dynamic>> updateStatus(Map<String, dynamic> body) async {
    final response = await _dio.put('/statuses', data: body);
    return response.data;
  }

  // ==================== CHATS ====================
  Future<Chat> createChat(Map<String, dynamic> body) async {
    final response = await _dio.post('/chats/create', data: body);
    return Chat.fromJson(response.data);
  }

  Future<Map<String, dynamic>> listChats(int page, int perPage) async {
    final response = await _dio.get('/chats/list', queryParameters: {
      'page': page,
      'per_page': perPage,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> deleteChat(int chatId) async {
    final response = await _dio.delete('/chats/$chatId');
    return response.data;
  }

  Future<Map<String, dynamic>> deleteChatHistory(int chatId) async {
    final response = await _dio.delete('/chats/$chatId/history');
    return response.data;
  }

  Future<Map<String, dynamic>> setChatPublic(Map<String, dynamic> body) async {
    final response = await _dio.post('/chats/set_public', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> setSlowMode(Map<String, dynamic> body) async {
    final response = await _dio.post('/chats/set_slow_mode', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> getChatByInvite(String code) async {
    final response = await _dio.get('/chats/by_invite/$code');
    return response.data;
  }

  // ==================== CHAT MEMBERS ====================
  Future<List<Map<String, dynamic>>> getChatMembers(int chatId) async {
    try {
      // Правильный эндпоинт согласно серверу: /chats/members/{chat_id}
      final response = await _dio.get('/chats/members/$chatId');
      if (response.data is Map && response.data['members'] != null) {
        return (response.data['members'] as List).cast<Map<String, dynamic>>();
      } else if (response.data is List) {
        return (response.data as List).cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      AppLogger.e('Failed to get chat members', 'API', e);
      return [];
    }
  }

  Future<Map<String, dynamic>> addChatMember(Map<String, dynamic> body) async {
    // Правильный эндпоинт согласно серверу: /chats/members/add
    final response = await _dio.post('/chats/members/add', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> removeChatMember(Map<String, dynamic> body) async {
    final response = await _dio.post('/chats/members/remove', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> setChatMemberRole(Map<String, dynamic> body) async {
    final response = await _dio.post('/chats/members/role', data: body);
    return response.data;
  }

  // ==================== MESSAGES ====================
  // Удалены неиспользуемые endpoints: /messages/send, /messages/edit, /messages/pin, /messages/react
  // Оставлены только history endpoints которые работают на сервере

  Future<List<Message>> getDMHistory(String targetId, {int? limit, int? offset}) async {
    final response = await _dio.get('/messages/history/dm/$targetId', queryParameters: {
      if (limit != null) 'limit': limit,
      if (offset != null) 'offset': offset,
    });
    
    // Сервер теперь возвращает {messages: [...], total: N}
    final data = response.data as Map<String, dynamic>;
    final messagesList = data['messages'] as List;
    return messagesList.map((e) {
      final json = e as Map<String, dynamic>;
      // Маппинг from/to → senderId/recipientId для совместимости с сервером
      return Message.fromJson({
        ...json,
        'senderId': json['senderId'] ?? json['from'],
        'recipientId': json['recipientId'] ?? json['to'],
      });
    }).toList();
  }

  Future<List<Message>> getChatHistory(int chatId, {int? limit, int? offset}) async {
    final response = await _dio.get('/messages/history/chat/$chatId', queryParameters: {
      if (limit != null) 'limit': limit,
      if (offset != null) 'offset': offset,
    });
    
    // Обработка разных форматов ответа
    if (response.data is List) {
      return (response.data as List).map((e) {
        final json = e as Map<String, dynamic>;
        // Маппинг from/to → senderId/recipientId
        return Message.fromJson({
          ...json,
          'senderId': json['senderId'] ?? json['from'],
          'recipientId': json['recipientId'] ?? json['to'],
        });
      }).toList();
    } else if (response.data is Map) {
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('messages')) {
        return (data['messages'] as List).map((e) {
          final json = e as Map<String, dynamic>;
          // Маппинг from/to → senderId/recipientId
          return Message.fromJson({
            ...json,
            'senderId': json['senderId'] ?? json['from'],
            'recipientId': json['recipientId'] ?? json['to'],
          });
        }).toList();
      } else if (data.containsKey('data')) {
        return (data['data'] as List).map((e) {
          final json = e as Map<String, dynamic>;
          // Маппинг from/to → senderId/recipientId
          return Message.fromJson({
            ...json,
            'senderId': json['senderId'] ?? json['from'],
            'recipientId': json['recipientId'] ?? json['to'],
          });
        }).toList();
      }
      return [];
    }
    return [];
  }

  // ==================== MESSAGE MANAGEMENT ====================
  // ✅ НОВОЕ: Эти операции теперь работают через WebSocket для синхронизации
  // Оставлены для обратной совместимости, но рекомендуется использовать WebSocket
  
  // ==================== INVITES ====================
  
  /// Создать пригласительную ссылку (owner/admin only)
  Future<Map<String, dynamic>> createInviteLink({
    required int chatId,
    int ttlMinutes = 1440,  // 24 часа по умолчанию
    int maxUses = 0,        // 0 = безлимит
  }) async {
    final response = await _dio.post('/invites/create', data: {
      'chat_id': chatId,
      'ttl_minutes': ttlMinutes,
      'max_uses': maxUses,
    });
    return response.data;
  }

  /// Присоединиться к группе по коду приглашения
  Future<Map<String, dynamic>> joinByInviteCode(String code) async {
    final response = await _dio.post('/invites/join', data: {
      'code': code,
    });
    return response.data;
  }

  /// Получить информацию о приглашении (без авторизации)
  Future<Map<String, dynamic>> getInviteInfo(String code) async {
    final response = await _dio.get('/invites/info/$code');
    return response.data;
  }

  // Старые методы для обратной совместимости
  @Deprecated('Use createInviteLink instead')
  Future<ChatInvite> createInvite(Map<String, dynamic> body) async {
    final response = await _dio.post('/invites/create', data: body);
    return ChatInvite.fromJson(response.data);
  }

  @Deprecated('Use joinByInviteCode instead')
  Future<Map<String, dynamic>> joinByInvite(Map<String, dynamic> body) async {
    final response = await _dio.post('/invites/join', data: body);
    return response.data;
  }

  // ==================== AVATARS ====================
  Future<Map<String, dynamic>> uploadAvatar(MultipartFile file) async {
    final formData = FormData.fromMap({'file': file});
    final response = await _dio.post('/avatar/upload', data: formData);
    return response.data;
  }

  Future<Map<String, dynamic>> deleteAvatar() async {
    final response = await _dio.delete('/avatar');
    return response.data;
  }

  Future<List<int>> getAvatar(String userId) async {
    final response = await _dio.get('/avatar/$userId');

    // Сервер возвращает JSON с base64 encoded контентом
    if (response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      if (data['ok'] == true && data['content'] != null) {
        // Декодируем base64 в байты
        return base64.decode(data['content'] as String);
      }
    }

    // Если аватар не найден или ошибка, возвращаем пустой массив
    return [];
  }

  // ==================== WEBRTC ====================
  Future<Map<String, dynamic>> getIceServers() async {
    final response = await _dio.get('/ice_servers');
    return response.data;
  }

  // ==================== PUSH NOTIFICATIONS ====================
  Future<Map<String, dynamic>> registerPush(Map<String, dynamic> body) async {
    final response = await _dio.post('/register_push', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> getVapidPublicKey() async {
    final response = await _dio.get('/vapid_public_key');
    return response.data;
  }

  // ==================== SESSIONS ====================
  Future<List<Map<String, dynamic>>> getSessions() async {
    // ✅ User-Agent уже установлен в Dio BaseOptions (auth_provider.dart)
    final response = await _dio.get('/sessions/');
    
    // Обработка разных форматов ответа
    if (response.data is List) {
      return List<Map<String, dynamic>>.from(response.data);
    } else if (response.data is Map) {
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('sessions')) {
        return List<Map<String, dynamic>>.from(data['sessions']);
      } else if (data.containsKey('data')) {
        return List<Map<String, dynamic>>.from(data['data']);
      }
    }
    return [];
  }

  Future<Map<String, dynamic>> revokeAllSessions() async {
    // ✅ User-Agent уже установлен в Dio BaseOptions (auth_provider.dart)
    final response = await _dio.delete('/sessions/revoke_all');
    return response.data;
  }

  // ✅ Удалить одну сессию
  Future<Map<String, dynamic>> deleteSession(int sessionId) async {
    // ✅ User-Agent уже установлен в Dio BaseOptions (auth_provider.dart)
    final response = await _dio.delete('/sessions/$sessionId');
    return response.data;
  }

  // ==================== DEVICES ====================
  Future<Map<String, dynamic>> registerDevice(Map<String, dynamic> body) async {
    final response = await _dio.post('/devices/register', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> refreshDevice(Map<String, dynamic> body) async {
    final response = await _dio.post('/devices/refresh', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> revokeDevice(Map<String, dynamic> body) async {
    final deviceId = body['device_id'];
    final response = await _dio.delete('/devices/revoke/$deviceId');
    return response.data;
  }

  Future<Map<String, dynamic>> authorizeDevice(Map<String, dynamic> body) async {
    final response = await _dio.post('/devices/authorize', data: body);
    return response.data;
  }

  // ==================== USER BLOCKING ====================
  Future<Map<String, dynamic>> blockUser(String uniqueId) async {
    final response = await _dio.post('/users/block', data: {'unique_id': uniqueId});
    return response.data;
  }

  Future<Map<String, dynamic>> unblockUser(String uniqueId) async {
    final response = await _dio.post('/users/unblock', data: {'unique_id': uniqueId});
    return response.data;
  }

  Future<List<String>> getBlockedUsers() async {
    final response = await _dio.get('/users/blocked');
    if (response.data is List) {
      return (response.data as List).cast<String>();
    } else if (response.data is Map && response.data['blocked_users'] != null) {
      return (response.data['blocked_users'] as List).cast<String>();
    }
    return [];
  }

  // ==================== NOTIFICATION SETTINGS ====================
  Future<Map<String, dynamic>> updateNotificationSettings(Map<String, dynamic> body) async {
    final response = await _dio.put('/settings/notifications', data: body);
    return response.data;
  }

  Future<Map<String, dynamic>> getNotificationSettings() async {
    final response = await _dio.get('/settings/notifications');
    return response.data;
  }

  // ==================== SECURITY ====================
  
  /// Получить статус подозрительной деятельности
  Future<Map<String, dynamic>> getSuspiciousActivityStatus() async {
    final response = await _dio.get('/security/suspicious-activity-status');
    return response.data;
  }

  /// Получить полные данные аналитики безопасности
  Future<Map<String, dynamic>> getSecurityAnalytics() async {
    final response = await _dio.get('/security/analytics');
    return response.data;
  }

  /// Отклонить алерт (подтвердить что это вы)
  Future<Map<String, dynamic>> dismissAlert() async {
    final response = await _dio.post('/security/dismiss-alert');
    return response.data;
  }

  /// Заблокировать аккаунт
  Future<Map<String, dynamic>> blockAccount({int durationMinutes = 60}) async {
    final response = await _dio.post(
      '/security/block-account',
      queryParameters: {'duration_minutes': durationMinutes},
    );
    return response.data;
  }

}
