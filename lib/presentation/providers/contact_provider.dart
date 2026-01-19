import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/remote/api_service.dart';
import '../../data/models/user_model.dart';
import '../../core/utils/logger.dart';
import '../../core/utils/id_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_provider.dart';
import '../../core/api/api.dart';
// NativeNotificationService удалён
// import '../../features/notifications/services/native_notification_service.dart';
import '../../data/models/contact_model.dart';
import '../../core/constants/app_constants.dart' as constants;
import 'avatar_provider.dart';
import '../../core/services/data_cache_service.dart';

/// Модель входящего запроса на подписку
class SubscriptionRequest {
  final String uniqueId;
  final String? username;
  final String? phone;
  final DateTime? createdAt;

  SubscriptionRequest({
    required this.uniqueId,
    this.username,
    this.phone,
    this.createdAt,
  });

  String get displayName => username ?? phone ?? uniqueId;
}

/// Состояние контактов
class ContactsState {
  final List<ContactModel> contacts;
  final List<SubscriptionRequest> pendingRequests;
  final bool isLoading;
  final bool isLoaded; // ✅ НОВОЕ: Флаг что данные загружены
  final String? error;

  ContactsState({
    this.contacts = const [],
    this.pendingRequests = const [],
    this.isLoading = false,
    this.isLoaded = false, // ✅ По умолчанию не загружены
    this.error,
  });

  ContactsState copyWith({
    List<ContactModel>? contacts,
    List<SubscriptionRequest>? pendingRequests,
    bool? isLoading,
    bool? isLoaded,
    String? error,
  }) {
    return ContactsState(
      contacts: contacts ?? this.contacts,
      pendingRequests: pendingRequests ?? this.pendingRequests,
      isLoading: isLoading ?? this.isLoading,
      isLoaded: isLoaded ?? this.isLoaded,
      error: error,
    );
  }
}

/// Провайдер управления контактами
class ContactsNotifier extends StateNotifier<ContactsState> {
  final ApiService _apiService;
  final Ref ref;
  late final DataCacheService _cacheService;

  ContactsNotifier(this._apiService, this.ref) : super(ContactsState()) {
    _cacheService = DataCacheService(ref.read(storageServiceProvider));
    // ✅ КРИТИЧЕСКОЕ: Загружаем кэшированные данные при инициализации
    _loadCachedData();
  }

  /// ✅ НОВОЕ: Загрузка кэшированных данных (БЕЗ сетевых запросов)
  Future<void> _loadCachedData() async {
    try {
      // Загружаем кэшированные контакты
      final cachedContacts = await _cacheService.getCachedContacts();
      if (cachedContacts != null && cachedContacts.isNotEmpty) {
        final contacts = cachedContacts.map((contactData) {
          return ContactModel(
            id: contactData['userId'] ?? '',
            addedAt: DateTime.tryParse(contactData['lastSeen'] ?? '') ?? DateTime.now(),
            user: UserModel(
              id: 0,
              uniqueId: contactData['userId'] ?? '',
              name: contactData['name'] ?? contactData['phone'] ?? contactData['userId'] ?? '',
              nickname: contactData['name'] ?? contactData['phone'] ?? contactData['userId'] ?? '',
              phone: contactData['phone'],
              bio: contactData['name'],
              avatarUrl: contactData['avatarUrl'],
              publicE2EKey: '',
              status: contactData['status'] == 'online' ? constants.UserStatus.online : constants.UserStatus.offline,
              lastActivity: DateTime.tryParse(contactData['lastSeen'] ?? ''),
              createdAt: DateTime.now(),
            ),
            status: ContactStatus.accepted,
          );
        }).toList();
        
        state = state.copyWith(contacts: contacts, isLoaded: true);
        AppLogger.i('✅ Loaded ${contacts.length} cached contacts', 'Contact');
      }

      // Загружаем кэшированные запросы на подписку
      final cachedRequests = await _cacheService.getCachedSubscriptionRequests();
      if (cachedRequests != null && cachedRequests.isNotEmpty) {
        final requests = cachedRequests.map((reqData) {
          return SubscriptionRequest(
            uniqueId: reqData['unique_id'] ?? '',
            username: reqData['username'],
            phone: reqData['phone'],
            createdAt: DateTime.tryParse(reqData['created_at'] ?? ''),
          );
        }).toList();
        
        state = state.copyWith(pendingRequests: requests);
        AppLogger.i('✅ Loaded ${requests.length} cached subscription requests', 'Contact');
      }
    } catch (e) {
      AppLogger.w('Failed to load cached contact data', 'Contact', e);
    }
  }

  /// ✅ ОПТИМИЗИРОВАННАЯ загрузка контактов - только при необходимости
  Future<void> ensureLoaded() async {
    if (state.isLoaded && !state.isLoading) {
      AppLogger.d('Contacts already loaded, skipping', 'Contact');
      return;
    }
    await loadContacts();
  }

  /// ✅ ОПТИМИЗИРОВАННАЯ загрузка контактов с кэшированием
  Future<void> loadContacts() async {
    try {
      // ОПТИМИЗАЦИЯ: Не загружаем повторно если уже загружаем
      if (state.isLoading) {
        AppLogger.d('Contact loading already in progress, skipping', 'Contact');
        return;
      }
      
      state = state.copyWith(isLoading: true, error: null);

      // Используем ProfileApi для получения контактов
      final response = await apiManager.profileApi.getContacts();
      
      // ✅ НОВОЕ: Кэшируем сырые данные для следующего запуска
      final contactsData = response.contacts.map((contact) => {
        'userId': contact.userId,
        'name': contact.name,
        'phone': contact.phone,
        'avatarUrl': contact.avatarUrl,
        'status': contact.status,
        'lastSeen': contact.lastSeen?.toIso8601String(),
      }).toList();
      await _cacheService.cacheContacts(contactsData);
      
      // Конвертируем Contact в ContactModel
      final contacts = response.contacts
          .map((contact) {
            // Removed debug log to reduce noise during contact loading
            // AppLogger.d('Loading contact: userId=${contact.userId}, name=${contact.name}, phone=${contact.phone}, avatar=${contact.avatarUrl}', 'Contact');
            return ContactModel(
              id: contact.userId,
              addedAt: contact.lastSeen ?? DateTime.now(),
              user: UserModel(
                id: 0, // Используем 0 так как Contact содержит только userId (String)
                uniqueId: contact.userId,
                name: contact.name ?? contact.phone ?? contact.userId,
                nickname: contact.name ?? contact.phone ?? contact.userId,
                phone: contact.phone,
                bio: contact.name,
                avatarUrl: contact.avatarUrl,
                publicE2EKey: '',
                status: contact.status == 'online' ? constants.UserStatus.online : constants.UserStatus.offline,
                lastActivity: contact.lastSeen,
                createdAt: DateTime.now(),
              ),
              status: ContactStatus.accepted,
            );
          })
          .toList()
        ..sort((a, b) => a.user.name.compareTo(b.user.name));

      state = state.copyWith(contacts: contacts, isLoading: false, isLoaded: true);
      AppLogger.i('Loaded ${contacts.length} contacts', 'Contact');
      
      // Загружаем аватары контактов в фоне
      _preloadContactAvatars(contacts);
      
      // Также загружаем входящие запросы
      await loadPendingRequests();
    } catch (e, stackTrace) {
      // ИСПРАВЛЕНИЕ: Улучшенная обработка сетевых ошибок
      String errorMessage = 'Не удалось загрузить контакты';
      
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection') ||
          e.toString().contains('HttpException')) {
        errorMessage = 'Ошибка соединения. Проверьте интернет';
        AppLogger.w('Network error while loading contacts', 'Contact', e);
      } else if (e.toString().contains('TimeoutException') ||
                 e.toString().contains('timeout')) {
        errorMessage = 'Превышено время ожидания';
        AppLogger.w('Timeout while loading contacts', 'Contact', e);
      } else if (e.toString().contains('401') || e.toString().contains('Unauthorized')) {
        errorMessage = 'Требуется повторная авторизация';
        AppLogger.e('Unauthorized error while loading contacts', 'Contact', e);
      } else {
        AppLogger.e('Failed to load contacts', 'Contact', e, stackTrace);
      }
      
      state = state.copyWith(isLoading: false, error: errorMessage);
    }
  }

  /// Добавить контакт
  Future<bool> addContact(String targetId) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      // ✅ ИСПРАВЛЕНО: Используем IdParser для валидации
      final cleanId = targetId.trim();
      if (!IdParser.isValidUserId(cleanId)) {
        IdParser.logInvalidId('ContactProvider.addContact', cleanId);
        throw Exception('Некорректный ID пользователя. Используйте 8-значный ID (например: 65351310)');
      }
      
      final normalizedId = IdParser.normalizeUserId(cleanId);
      if (normalizedId == null) {
        throw Exception('Не удалось обработать ID пользователя');
      }

      // ИСПРАВЛЕНИЕ: Получаем CSRF токен с сервера
      String? csrfToken;
      try {
        final csrfResponse = await _apiService.getCsrfToken();
        csrfToken = csrfResponse['csrf_token'] as String?;
        
        if (csrfToken != null) {
          // Сохраняем для последующего использования
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('csrf_token', csrfToken);
          AppLogger.d('CSRF token obtained and saved', 'Contact');
        }
      } catch (e) {
        AppLogger.w('Failed to get CSRF token: $e', 'Contact');
      }
      
      if (csrfToken == null || csrfToken.isEmpty) {
        AppLogger.e('CSRF token is required but not available', 'Contact');
        throw Exception('Не удалось получить CSRF токен');
      }

      // ✅ ИСПРАВЛЕНО: Используем нормализованный ID
      final requestBody = <String, dynamic>{
        'target_id': normalizedId,
        'secret': false,
        'csrf_token': csrfToken,
      };
      
      AppLogger.d('Adding contact with body: $requestBody (target_id type: ${normalizedId.runtimeType})', 'Contact');
      
      await _apiService.subscribe(requestBody);
      
      // Перезагружаем список контактов
      await loadContacts();
      
      AppLogger.i('Contact added successfully: $cleanId', 'Contact');
      
      // Убираем загрузку и показываем успех
      state = state.copyWith(isLoading: false, error: null);
      
      // Показываем системное уведомление
      // final notifications = NativeNotificationService(); // Удалён
      // await notifications.showSuccess(
      //   title: 'Контакт добавлен',
      //   message: 'Запрос на добавление пользователя $cleanId отправлен',
      // );
      
      return true;
    } catch (e, stackTrace) {
      // ИСПРАВЛЕНИЕ: Детальная обработка ошибок
      String errorMessage = 'Не удалось добавить контакт';
      
      if (e.toString().contains('SocketException') || 
          e.toString().contains('Connection') ||
          e.toString().contains('HttpException')) {
        errorMessage = 'Ошибка соединения с сервером';
        AppLogger.w('Network error while adding contact', 'Contact', e);
      } else if (e.toString().contains('404') || e.toString().contains('Not Found') ||
                 e.toString().contains('пользователь не найден') ||
                 e.toString().contains('user not found')) {
        errorMessage = '❌ Целевой пользователь \'$targetId\' не найден';
        AppLogger.w('⚠️ User not found: $targetId', 'Contact');
      } else if (e.toString().contains('400') || e.toString().contains('Bad Request')) {
        errorMessage = 'Неверный формат ID пользователя. Используйте 8-значный ID (например: 65351310)';
        AppLogger.w('Bad request while adding contact: $targetId', 'Contact', e);
      } else if (e.toString().contains('403') || e.toString().contains('Forbidden')) {
        errorMessage = 'Доступ запрещен. Проверьте авторизацию';
        AppLogger.w('Forbidden error while adding contact', 'Contact', e);
      } else if (e.toString().contains('409') || e.toString().contains('Conflict')) {
        errorMessage = 'Контакт уже добавлен';
        AppLogger.w('Contact already exists: $targetId', 'Contact');
      } else if (e is Exception) {
        // Наши собственные исключения с валидацией
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        AppLogger.w('Validation error: $errorMessage', 'Contact');
      } else {
        // Логируем полную ошибку для отладки
        AppLogger.e('Failed to add contact: $targetId', 'Contact', e, stackTrace);
        errorMessage = 'Ошибка: ${e.toString()}';
      }
      
      state = state.copyWith(isLoading: false, error: errorMessage);
      
      // Показываем системное уведомление об ошибке
      // final notifications = NativeNotificationService(); // Удалён
      // await notifications.showError(
      //   title: 'Ошибка добавления контакта',
      //   message: errorMessage,
      // );
      
      return false;
    }
  }

  /// Загрузить входящие запросы на подписку
  Future<void> loadPendingRequests() async {
    try {
      AppLogger.d('Loading pending subscription requests', 'Contact');
      
      final requests = await _apiService.getSubscriptionRequests();
      
      final pendingRequests = requests.map((req) {
        return SubscriptionRequest(
          uniqueId: req['unique_id'] as String,
          username: req['username'] as String?,
          phone: req['phone'] as String?,
          createdAt: req['created_at'] != null 
            ? DateTime.tryParse(req['created_at'] as String)
            : null,
        );
      }).toList();
      
      state = state.copyWith(pendingRequests: pendingRequests);
      AppLogger.i('Loaded ${pendingRequests.length} pending requests', 'Contact');
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load pending requests', 'Contact', e, stackTrace);
      // Не показываем ошибку пользователю, просто логируем
    }
  }

  /// Подтвердить входящий запрос на подписку
  Future<bool> acceptSubscriptionRequest(String targetId) async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      
      // Получаем CSRF токен
      String? csrfToken;
      try {
        final csrfResponse = await _apiService.getCsrfToken();
        csrfToken = csrfResponse['csrf_token'] as String?;
        
        if (csrfToken != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('csrf_token', csrfToken);
          AppLogger.d('CSRF token obtained for confirm', 'Contact');
        }
      } catch (e) {
        AppLogger.w('Failed to get CSRF token: $e', 'Contact');
      }
      
      if (csrfToken == null || csrfToken.isEmpty) {
        throw Exception('Не удалось получить CSRF токен');
      }
      
      // ✅ ИСПРАВЛЕНО: Валидация targetId перед подтверждением
      if (!IdParser.isValidUserId(targetId)) {
        IdParser.logInvalidId('ContactProvider.acceptSubscriptionRequest', targetId);
        throw Exception('Некорректный ID пользователя для подтверждения');
      }
      
      final normalizedId = IdParser.normalizeUserId(targetId);
      if (normalizedId == null) {
        throw Exception('Не удалось обработать ID пользователя');
      }
      
      // Подтверждаем подписку
      final requestBody = <String, dynamic>{
        'target_id': normalizedId,
        'secret': false,
        'csrf_token': csrfToken,
      };
      
      await _apiService.confirmSubscribe(requestBody);
      
      // Удаляем из списка pending
      final updatedRequests = state.pendingRequests
          .where((req) => req.uniqueId != targetId)
          .toList();
      state = state.copyWith(pendingRequests: updatedRequests, isLoading: false);
      
      // Перезагружаем контакты
      await loadContacts();
      
      AppLogger.i('Subscription request accepted: $targetId', 'Contact');
      
      // Показываем уведомление
      // final notifications = NativeNotificationService(); // Удалён
      // await notifications.showSuccess(
      //   title: 'Запрос принят',
      //   message: 'Пользователь добавлен в контакты',
      // );
      
      return true;
    } catch (e, stackTrace) {
      String errorMessage = 'Не удалось принять запрос';
      
      if (e.toString().contains('404')) {
        errorMessage = 'Запрос не найден';
      } else if (e.toString().contains('403')) {
        errorMessage = 'Доступ запрещен';
      } else if (e is Exception) {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      }
      
      AppLogger.e('Failed to accept request: $targetId', 'Contact', e, stackTrace);
      state = state.copyWith(isLoading: false, error: errorMessage);
      
      // final notifications = NativeNotificationService(); // Удалён
      // await notifications.showError(
      //   title: 'Ошибка',
      //   message: errorMessage,
      // );
      
      return false;
    }
  }

  /// Отклонить входящий запрос на подписку
  Future<bool> rejectSubscriptionRequest(String targetId) async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      
      // Получаем CSRF токен
      String? csrfToken;
      try {
        final csrfResponse = await _apiService.getCsrfToken();
        csrfToken = csrfResponse['csrf_token'] as String?;
        
        if (csrfToken != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('csrf_token', csrfToken);
          AppLogger.d('CSRF token obtained for reject', 'Contact');
        }
      } catch (e) {
        AppLogger.w('Failed to get CSRF token: $e', 'Contact');
      }
      
      if (csrfToken == null || csrfToken.isEmpty) {
        throw Exception('Не удалось получить CSRF токен');
      }
      
      // ✅ ИСПРАВЛЕНО: Валидация targetId перед отклонением
      if (!IdParser.isValidUserId(targetId)) {
        IdParser.logInvalidId('ContactProvider.rejectSubscriptionRequest', targetId);
        throw Exception('Некорректный ID пользователя для отклонения');
      }
      
      final normalizedId = IdParser.normalizeUserId(targetId);
      if (normalizedId == null) {
        throw Exception('Не удалось обработать ID пользователя');
      }
      
      // Отклоняем подписку
      final requestBody = <String, dynamic>{
        'target_id': normalizedId,
        'csrf_token': csrfToken,
      };
      
      await _apiService.rejectSubscribe(requestBody);
      
      // Удаляем из списка pending
      final updatedRequests = state.pendingRequests
          .where((req) => req.uniqueId != targetId)
          .toList();
      state = state.copyWith(pendingRequests: updatedRequests, isLoading: false);
      
      AppLogger.i('Subscription request rejected: $targetId', 'Contact');
      
      // Показываем уведомление
      // final notifications = NativeNotificationService(); // Удалён
      // await notifications.showSuccess(
      //   title: 'Запрос отклонен',
      //   message: 'Запрос на добавление отклонен',
      // );
      
      return true;
    } catch (e, stackTrace) {
      String errorMessage = 'Не удалось отклонить запрос';
      
      if (e.toString().contains('404')) {
        errorMessage = 'Запрос не найден';
      } else if (e.toString().contains('403')) {
        errorMessage = 'Доступ запрещен';
      } else if (e is Exception) {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      }
      
      AppLogger.e('Failed to reject request: $targetId', 'Contact', e, stackTrace);
      state = state.copyWith(isLoading: false, error: errorMessage);
      
      // final notifications = NativeNotificationService(); // Удалён
      // await notifications.showError(
      //   title: 'Ошибка',
      //   message: errorMessage,
      // );
      
      return false;
    }
  }

  /// Обновить контакт
  void updateContact(ContactModel contact) {
    final index = state.contacts.indexWhere((c) => c.user.uniqueId == contact.user.uniqueId);
    if (index != -1) {
      final updatedContacts = List<ContactModel>.from(state.contacts);
      updatedContacts[index] = contact;
      state = state.copyWith(contacts: updatedContacts);
    }
  }

  /// Удалить контакт
  Future<bool> removeContact(String uniqueId) async {
    AppLogger.i('Removing contact: $uniqueId', 'Contact');
    
    try {
      // Показываем индикатор загрузки
      state = state.copyWith(isLoading: true);
      
      // Получаем CSRF токен
      final storage = ref.read(storageServiceProvider);
      final csrfToken = await storage.getCsrfToken();
      
      if (csrfToken == null) {
        throw Exception('CSRF токен не найден');
      }
      
      // Вызываем API для отписки
      final requestBody = {
        'target_id': int.tryParse(uniqueId) ?? uniqueId,
        'csrf_token': csrfToken,
      };
      
      await _apiService.unsubscribe(requestBody);
      
      // Удаляем из локального списка
      final updatedContacts = state.contacts.where((c) => c.user.uniqueId != uniqueId).toList();
      state = state.copyWith(
        contacts: updatedContacts, 
        isLoading: false,
        error: null,
      );
      
      AppLogger.i('Contact removed successfully: $uniqueId', 'Contact');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to remove contact', 'Contact', e, stackTrace);
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  /// Предзагрузить аватары контактов в фоне
  void _preloadContactAvatars(List<ContactModel> contacts) {
    // Запускаем загрузку аватаров в фоне без ожидания
    Future.microtask(() async {
      try {
        final userIds = contacts.map((c) => c.user.uniqueId).toList();
        if (userIds.isNotEmpty) {
          final avatarNotifier = ref.read(avatarCacheProvider.notifier);
          await avatarNotifier.preloadAvatars(userIds);
          AppLogger.i('📥 Preloaded ${userIds.length} contact avatars', 'Contact');
        }
      } catch (e) {
        AppLogger.w('Failed to preload contact avatars', 'Contact', e);
      }
    });
  }
}

/// Провайдер контактов
final contactsProvider = StateNotifierProvider<ContactsNotifier, ContactsState>((ref) {
  throw UnimplementedError('ContactsProvider not initialized');
});
