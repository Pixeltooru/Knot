import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/utils/logger.dart';
import '../../../domain/services/storage_service.dart';
import '../../../data/remote/api_service.dart';
import 'image_converter_service.dart';

/// Сервис для работы с аватарами пользователей
class AvatarService {
  static const String _tag = 'AvatarService';
  static const String _cachePrefix = 'avatar_cache_';
  
  final ApiService _apiService;
  final StorageServiceExtended storage; // Made public for provider access
  
  // Кэш загруженных аватаров
  final Map<String, Uint8List> _avatarCache = {};
  
  AvatarService({
    required ApiService apiService,
    required this.storage,
  }) : _apiService = apiService;
  
  /// Инициализация сервиса
  Future<void> initialize() async {
    try {
      AppLogger.i('🎨 Initializing avatar service', _tag);
      // Шифрование аватаров отключено - используем plain storage
    } catch (e) {
      AppLogger.e('Failed to initialize avatar service', _tag, e);
    }
  }
  
  /// Загрузка и шифрование аватара пользователя
  Future<void> uploadAvatar(String imagePath) async {
    try {
      AppLogger.i('📤 Uploading avatar from: $imagePath', _tag);
      
      // Читаем файл изображения
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Avatar file not found: $imagePath');
      }
      
      // Конвертируем в WebP если необходимо
      String finalImagePath = imagePath;
      if (ImageConverterService.needsConversion(imagePath)) {
        AppLogger.i('🖼️ Converting image to WebP format...', _tag);
        try {
          final converter = ImageConverterService();
          finalImagePath = await converter.convertToWebP(imagePath);
          AppLogger.i('✅ Image converted to WebP', _tag);
        } catch (e) {
          AppLogger.w('Failed to convert to WebP, using original: $e', _tag);
          finalImagePath = imagePath;
        }
      }
      
      final imageBytes = await File(finalImagePath).readAsBytes();
      
      // Проверяем размер файла (макс 2 МБ)
      if (imageBytes.length > 2 * 1024 * 1024) {
        throw Exception('Avatar file too large (max 2MB)');
      }
      
      AppLogger.d('Avatar size: ${imageBytes.length} bytes', _tag);

      // ✅ УПРОЩЕНО: Отправляем без шифрования
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          imageBytes,
          filename: 'avatar.webp',
          contentType: DioMediaType.parse('image/webp'),
        ),
      });
      
      final response = await _apiService.dio.post('/avatar/upload', data: formData);
      
      if (response.data['ok'] == true) {
        AppLogger.i('✅ Avatar uploaded successfully', _tag);
        
        // Очищаем временные файлы
        try {
          if (finalImagePath != imagePath) {
            await File(finalImagePath).delete();
            AppLogger.d('Deleted temporary WebP file', _tag);
          }
        } catch (e) {
          AppLogger.w('Failed to delete temporary file', _tag, e);
        }
        
        // Сохраняем в локальный кэш
        final currentUserId = await _getCurrentUserId();
        if (currentUserId != null) {
          _avatarCache[currentUserId] = imageBytes;
          await _saveToLocalCache(currentUserId, imageBytes);
        }
      } else {
        throw Exception('Server returned error: ${response.data}');
      }
    } catch (e) {
      AppLogger.e('Failed to upload avatar', _tag, e);
      rethrow;
    }
  }
  
  /// Получение аватара пользователя
  Future<Uint8List?> getAvatar(String userId, {bool forceRefresh = false}) async {
    try {
      AppLogger.d('📥 Getting avatar for user: $userId', _tag);
      
      // Проверяем кэш в памяти
      if (!forceRefresh && _avatarCache.containsKey(userId)) {
        AppLogger.d('✅ Avatar found in memory cache', _tag);
        return _avatarCache[userId];
      }
      
      // Проверяем локальный кэш
      if (!forceRefresh) {
        final cachedData = await _loadFromLocalCache(userId);
        if (cachedData != null) {
          AppLogger.d('✅ Avatar found in local cache', _tag);
          _avatarCache[userId] = cachedData;
          return cachedData;
        }
      }
      
      // Загружаем с сервера
      try {
        final response = await _apiService.dio.get('/avatar/$userId').timeout(
          const Duration(seconds: 10),
          onTimeout: () => throw Exception('Avatar download timeout'),
        );
        
        Uint8List? avatarBytes;
        
        if (response.data is Map) {
          final data = response.data as Map;
          
          // Вариант 1: Base64 аватар в поле 'content' (формат AvatarImage)
          if (data['ok'] == true && data['content'] != null) {
            try {
              final avatarBase64 = data['content'] as String;
              avatarBytes = base64Decode(avatarBase64);
              AppLogger.i('✅ Avatar downloaded (content base64) for user: $userId', _tag);
            } catch (e) {
              AppLogger.w('Failed to decode content base64 avatar for user: $userId - $e', _tag);
            }
          }
          
          // Вариант 2: Base64 аватар в поле 'avatar'
          if (avatarBytes == null && data['avatar'] != null) {
            try {
              final avatarBase64 = data['avatar'] as String;
              // Убираем data:image/... prefix если есть
              final base64Data = avatarBase64.contains(',')
                  ? avatarBase64.split(',').last
                  : avatarBase64;
              avatarBytes = base64Decode(base64Data);
              AppLogger.i('✅ Avatar downloaded (base64) for user: $userId', _tag);
            } catch (e) {
              AppLogger.w('Failed to decode base64 avatar for user: $userId - $e', _tag);
            }
          }
          
          // Вариант 3: URL аватара - загружаем отдельно
          if (avatarBytes == null && data['avatar_url'] != null) {
            try {
              final avatarUrl = data['avatar_url'] as String;
              if (avatarUrl.isNotEmpty) {
                final imageResponse = await _apiService.dio.get<List<int>>(
                  avatarUrl,
                  options: Options(responseType: ResponseType.bytes),
                ).timeout(const Duration(seconds: 10));
                
                if (imageResponse.data != null) {
                  avatarBytes = Uint8List.fromList(imageResponse.data!);
                  AppLogger.i('✅ Avatar downloaded from URL for user: $userId', _tag);
                }
              }
            } catch (e) {
              AppLogger.w('Failed to download avatar from URL for user: $userId - $e', _tag);
            }
          }
        } else if (response.data is List<int>) {
          // Вариант 4: Прямые байты изображения
          avatarBytes = Uint8List.fromList(response.data as List<int>);
          AppLogger.i('✅ Avatar downloaded (bytes) for user: $userId', _tag);
        } else if (response.data is String) {
          // Вариант 6: Base64 строка напрямую
          try {
            final base64Data = (response.data as String).contains(',')
                ? (response.data as String).split(',').last
                : response.data as String;
            avatarBytes = base64Decode(base64Data);
            AppLogger.i('✅ Avatar downloaded (base64 string) for user: $userId', _tag);
          } catch (e) {
            AppLogger.w('Failed to decode base64 string avatar for user: $userId - $e', _tag);
          }
        }
        
        if (avatarBytes != null) {
          // Сохраняем в кэш
          _avatarCache[userId] = avatarBytes;
          await _saveToLocalCache(userId, avatarBytes);
          return avatarBytes;
        }
      } on DioException catch (e) {
        // Логируем ошибку Dio но не прерываем
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          AppLogger.w('Avatar download timeout for user: $userId', _tag);
        } else if (e.response?.statusCode == 404) {
          AppLogger.d('No avatar found for user: $userId (404)', _tag);
        } else {
          AppLogger.w('Avatar download failed for user: $userId - ${e.message}', _tag);
        }
      }
      
      return null;
    } catch (e) {
      AppLogger.e('Failed to get avatar for user: $userId', _tag, e);
      return null;
    }
  }
  
  /// Удаление аватара текущего пользователя
  Future<void> deleteAvatar() async {
    try {
      AppLogger.i('🗑 Deleting avatar', _tag);
      
      final response = await _apiService.deleteAvatar();
      
      if (response['ok'] == true) {
        AppLogger.i('✅ Avatar deleted successfully', _tag);
        
        // Очищаем кэш
        final currentUserId = await _getCurrentUserId();
        if (currentUserId != null) {
          _avatarCache.remove(currentUserId);
          await _removeFromLocalCache(currentUserId);
        }
      } else {
        throw Exception('Server returned error: $response');
      }
    } catch (e) {
      AppLogger.e('Failed to delete avatar', _tag, e);
      rethrow;
    }
  }
  
  /// Предзагрузка аватаров для списка пользователей
  Future<void> preloadAvatars(List<String> userIds) async {
    AppLogger.d('📥 Preloading avatars for ${userIds.length} users', _tag);
    
    // Загружаем аватары параллельно
    final futures = userIds.map((userId) => getAvatar(userId));
    await Future.wait(futures, eagerError: false);
    
    AppLogger.d('✅ Avatar preloading completed', _tag);
  }
  
  /// Очистка кэша аватаров
  void clearCache() {
    AppLogger.i('🧹 Clearing avatar cache', _tag);
    _avatarCache.clear();
  }
  
  /// Получение текущего ID пользователя
  Future<String?> _getCurrentUserId() async {
    try {
      final userJson = await storage.getUser();
      if (userJson != null) {
        final userData = jsonDecode(userJson);
        return userData['id']?.toString() ?? userData['unique_id'];
      }
    } catch (e) {
      AppLogger.e('Failed to get current user ID', _tag, e);
    }
    return null;
  }
  
  /// Сохранение аватара в локальный кэш
  Future<void> _saveToLocalCache(String userId, Uint8List data) async {
    try {
      final key = '$_cachePrefix$userId';
      final encoded = base64Encode(data);
      await storage.saveData(key, encoded);
    } catch (e) {
      AppLogger.w('Failed to save avatar to local cache', _tag, e);
    }
  }
  
  /// Загрузка аватара из локального кэша
  Future<Uint8List?> _loadFromLocalCache(String userId) async {
    try {
      final key = '$_cachePrefix$userId';
      final encoded = await storage.getData(key);
      if (encoded != null) {
        return base64Decode(encoded);
      }
    } catch (e) {
      AppLogger.w('Failed to load avatar from local cache', _tag, e);
    }
    return null;
  }
  
  /// Удаление аватара из локального кэша
  Future<void> _removeFromLocalCache(String userId) async {
    try {
      final key = '$_cachePrefix$userId';
      await storage.deleteData(key);
    } catch (e) {
      AppLogger.w('Failed to remove avatar from local cache', _tag, e);
    }
  }
}
