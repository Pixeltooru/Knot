import 'dart:io';
import 'package:dio/dio.dart' show FormData, MultipartFile, DioMediaType;
import '../utils/logger.dart';
import 'api_core.dart';
import 'models/profile_models.dart';
import 'avatar_cache_service.dart';
import '../../features/avatar/services/image_converter_service.dart';

/// API для работы с профилем пользователя, контактами и аватарами
class ProfileApi {
  static const String _tag = 'ProfileApi';
  
  final ApiCore _apiCore;
  final AvatarCacheService _avatarCache;

  ProfileApi({
    required ApiCore apiCore,
    required AvatarCacheService avatarCache,
  })  : _apiCore = apiCore,
        _avatarCache = avatarCache;

  /// Получить CSRF токен для защиты от CSRF атак
  /// Требуется JWT токен в заголовке Authorization
  Future<String> getCsrfToken() async {
    try {
      
      final response = await _apiCore.get(
        path: '/csrf_token',
      );

      // ✅ ИСПРАВЛЕНО: _apiCore.get() возвращает только данные, не сам Response объект
      final csrfToken = response['csrf_token'] as String?;
      if (csrfToken != null && csrfToken.isNotEmpty) {
        AppLogger.d('✅ CSRF token received', _tag);
        return csrfToken;
      }

      throw Exception('Failed to get CSRF token: empty response');
    } catch (e) {
      AppLogger.e('Error getting CSRF token: $e', _tag);
      rethrow;
    }
  }

  /// Получить профиль пользователя
  /// [userId] - если null, получить свой профиль
  Future<UserProfile> getProfile({String? userId}) async {
    try {
      final endpoint = userId != null ? '/profile/$userId' : '/profile';
      AppLogger.d('📋 Fetching profile from $endpoint', _tag);
      
      final response = await _apiCore.get(path: endpoint);

      // ✅ ИСПРАВЛЕНО: _apiCore.get() возвращает только данные, не сам Response объект
      AppLogger.d('✅ Profile fetched successfully', _tag);
      return UserProfile.fromJson(response);
    } catch (e) {
      AppLogger.e('Error fetching profile: $e', _tag);
      rethrow;
    }
  }

  /// Обновить профиль пользователя
  Future<UserProfile> updateProfile({
    required String csrfToken,
    String? name,
    String? bio,
    String? status,
  }) async {
    try {
      AppLogger.d('✏️ Updating profile', _tag);
      
      final request = ProfileUpdateRequest(
        name: name,
        bio: bio,
        status: status,
        csrfToken: csrfToken,
      );

      final response = await _apiCore.put(
        path: '/profile',
        data: request.toJson(),
      );

      // ✅ ИСПРАВЛЕНО: _apiCore.put() возвращает только данные, не сам Response объект
      AppLogger.d('✅ Profile updated successfully', _tag);
      return UserProfile.fromJson(response);
    } catch (e) {
      AppLogger.e('Error updating profile: $e', _tag);
      rethrow;
    }
  }

  /// Получить аватар пользователя
  /// Сначала проверяет кеш, затем запрашивает с сервера
  /// При изменении аватара на сервере автоматически обновляет кеш
  Future<AvatarData> getAvatar(String userId) async {
    try {
      AppLogger.d('🖼️ Fetching avatar for user $userId', _tag);
      
      // Сначала проверяем кеш
      final cached = await _avatarCache.getCachedAvatar(userId);
      if (cached != null) {
        AppLogger.d('📦 Using cached avatar for $userId', _tag);
        return cached;
      }

      // Если кеша нет, запрашиваем с сервера
      final response = await _apiCore.get(
        path: '/avatar/$userId',
      );

      final avatarData = AvatarData.fromJson(response);
      
      // Сохраняем в кеш для будущих запросов
      await _avatarCache.cacheAvatar(userId, avatarData);
      
      AppLogger.d('✅ Avatar fetched and cached for $userId', _tag);
      return avatarData;
    } catch (e) {
      AppLogger.e('Error fetching avatar: $e', _tag);
      rethrow;
    }
  }

  /// Получить аватар с проверкой обновления
  /// Если аватар изменился на сервере, обновляет кеш
  Future<AvatarData> getAvatarWithUpdate(String userId) async {
    try {
      AppLogger.d('🔄 Fetching avatar with update check for $userId', _tag);
      
      // Всегда запрашиваем с сервера для проверки обновлений
      final response = await _apiCore.get(
        path: '/avatar/$userId',
      );

      final avatarData = AvatarData.fromJson(response);
      
      // Проверяем, изменился ли аватар
      final cached = await _avatarCache.getCachedAvatar(userId);
      if (cached == null || cached.content != avatarData.content) {
        AppLogger.d('🔄 Avatar updated for $userId, refreshing cache', _tag);
        await _avatarCache.invalidateAvatar(userId);
      }
      
      // Сохраняем новую версию в кеш
      await _avatarCache.cacheAvatar(userId, avatarData);
      
      AppLogger.d('✅ Avatar fetched with update check for $userId', _tag);
      return avatarData;
    } catch (e) {
      AppLogger.e('Error fetching avatar with update: $e', _tag);
      rethrow;
    }
  }

  /// Получить список контактов
  Future<ContactsResponse> getContacts({
    int page = 1,
    int pageSize = 20,
    String? search,
  }) async {
    try {
      AppLogger.d('👥 Fetching contacts (page=$page, size=$pageSize)', _tag);
      
      final queryParams = {
        'page': page,
        'page_size': pageSize,
        if (search != null) 'search': search,
      };

      final response = await _apiCore.get(
        path: '/contacts',
        queryParameters: queryParams,
      );

      // ✅ ИСПРАВЛЕНО: _apiCore.get() возвращает только данные (response.data), не сам Response объект
      AppLogger.d('✅ Contacts fetched successfully', _tag);
      return ContactsResponse.fromJson(response);
    } catch (e) {
      AppLogger.e('Error fetching contacts: $e', _tag);
      rethrow;
    }
  }

  /// Получить контакт по ID
  Future<Contact> getContact(String userId) async {
    try {
      AppLogger.d('👤 Fetching contact $userId', _tag);
      
      final response = await _apiCore.get(path: '/contacts/$userId');

      // ✅ ИСПРАВЛЕНО: _apiCore.get() возвращает только данные, не сам Response объект
      AppLogger.d('✅ Contact fetched successfully', _tag);
      return Contact.fromJson(response);
    } catch (e) {
      AppLogger.e('Error fetching contact: $e', _tag);
      rethrow;
    }
  }

  /// Поиск контактов
  Future<List<Contact>> searchContacts(String query) async {
    try {
      AppLogger.d('🔍 Searching contacts: $query', _tag);
      
      final response = await _apiCore.get(
        path: '/contacts/search',
        queryParameters: {'q': query},
      );

      // ✅ ИСПРАВЛЕНО: _apiCore.get() возвращает только данные, не сам Response объект
      final contacts = (response['contacts'] as List<dynamic>?)
          ?.map((e) => Contact.fromJson(e as Map<String, dynamic>))
          .toList() ?? [];
      
      AppLogger.d('✅ Found ${contacts.length} contacts', _tag);
      return contacts;
    } catch (e) {
      AppLogger.e('Error searching contacts: $e', _tag);
      rethrow;
    }
  }

  /// Очистить кеш аватаров
  Future<void> clearAvatarCache() async {
    try {
      await _avatarCache.clearAll();
      AppLogger.i('🗑️ Avatar cache cleared', _tag);
    } catch (e) {
      AppLogger.w('Error clearing avatar cache: $e', _tag);
    }
  }

  /// Получить статистику кеша аватаров
  Future<Map<String, dynamic>> getAvatarCacheStats() async {
    try {
      return await _avatarCache.getStats();
    } catch (e) {
      AppLogger.w('Error getting cache stats: $e', _tag);
      return {'error': e.toString()};
    }
  }

  /// Загрузить аватар на сервер
  /// ✅ ИСПРАВЛЕНО: Конвертирует в GIF перед загрузкой
  Future<void> uploadAvatar(String imagePath) async {
    try {
      AppLogger.d('📤 Uploading avatar from: $imagePath', _tag);
      
      // Проверяем что файл существует
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Avatar file not found: $imagePath');
      }
      
      // ✅ ИСПРАВЛЕНО: Конвертируем в GIF если необходимо
      String finalImagePath = imagePath;
      if (!imagePath.toLowerCase().endsWith('.gif')) {
        AppLogger.i('🖼️ Converting image to GIF format...', _tag);
        try {
          final converter = ImageConverterService();
          finalImagePath = await converter.convertToWebP(imagePath);
          AppLogger.i('✅ Image converted to GIF', _tag);
        } catch (e) {
          AppLogger.w('Failed to convert to GIF, using original: $e', _tag);
          finalImagePath = imagePath;
        }
      }
      
      final imageBytes = await File(finalImagePath).readAsBytes();
      
      // Проверяем размер (макс 2 МБ)
      if (imageBytes.length > 2 * 1024 * 1024) {
        throw Exception('Avatar file too large (max 2MB)');
      }
      
      AppLogger.d('Avatar size: ${imageBytes.length} bytes', _tag);
      
      // ✅ ИСПРАВЛЕНО: Всегда используем GIF MIME тип
      const String mimeType = 'image/gif';
      
      // Отправляем на сервер через Dio
      final dio = _apiCore.getDio();
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          imageBytes,
          filename: 'avatar.gif',
          contentType: DioMediaType.parse(mimeType),
        ),
      });
      
      await dio.post('/avatar/upload', data: formData);
      
      AppLogger.i('✅ Avatar uploaded successfully', _tag);
      
      // ✅ Очищаем временный файл если был конвертирован
      if (finalImagePath != imagePath) {
        try {
          await File(finalImagePath).delete();
          AppLogger.d('Deleted temporary GIF file', _tag);
        } catch (e) {
          AppLogger.w('Failed to delete temporary file: $e', _tag);
        }
      }
    } catch (e) {
      AppLogger.e('Error uploading avatar: $e', _tag);
      rethrow;
    }
  }

  /// Удалить аватар пользователя
  Future<void> deleteAvatar() async {
    try {
      AppLogger.i('🗑️ Deleting avatar', _tag);
      
      await _apiCore.delete(
        path: '/avatar',
      );
      
      AppLogger.i('✅ Avatar deleted successfully', _tag);
      
      // Очищаем весь кеш аватаров
      await _avatarCache.clearAll();
    } catch (e) {
      AppLogger.e('Error deleting avatar: $e', _tag);
      rethrow;
    }
  }
}
