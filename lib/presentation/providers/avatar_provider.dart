import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/avatar/services/avatar_service.dart';
import '../../core/utils/logger.dart';
import '../../core/di/service_locator.dart';

/// Provider для сервиса аватаров
final avatarServiceProvider = Provider<AvatarService>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  final storageService = ref.watch(storageServiceProvider);
  
  final avatarService = AvatarService(
    apiService: apiService,
    storage: storageService,
  );
  
  // Инициализируем сервис асинхронно
  avatarService.initialize().catchError((e) {
    AppLogger.e('Failed to initialize avatar service', 'AvatarProvider', e);
  });
  
  return avatarService;
});

/// Provider для кэша аватаров
final avatarCacheProvider = StateNotifierProvider<AvatarCacheNotifier, Map<String, Uint8List>>((ref) {
  final avatarService = ref.watch(avatarServiceProvider);
  return AvatarCacheNotifier(avatarService);
});

/// StateNotifier для управления кэшем аватаров
class AvatarCacheNotifier extends StateNotifier<Map<String, Uint8List>> {
  final AvatarService _avatarService;
  static const String _tag = 'AvatarCache';
  
  AvatarCacheNotifier(this._avatarService) : super({});
  
  /// Получить аватар пользователя из кэша или загрузить с сервера
  Future<Uint8List?> getAvatar(String userId, {bool forceRefresh = false}) async {
    try {
      // Проверяем кэш StateNotifier
      if (!forceRefresh && state.containsKey(userId)) {
        AppLogger.d('Avatar found in StateNotifier cache for: $userId', _tag);
        return state[userId];
      }
      
      // Загружаем через AvatarService
      final avatar = await _avatarService.getAvatar(userId, forceRefresh: forceRefresh);
      
      if (avatar != null) {
        // Обновляем кэш StateNotifier
        state = {...state, userId: avatar};
      }
      
      return avatar;
    } catch (e) {
      AppLogger.e('Failed to get avatar for: $userId', _tag, e);
      return null;
    }
  }
  
  /// Загрузить новый аватар
  Future<void> uploadAvatar(String imagePath) async {
    try {
      await _avatarService.uploadAvatar(imagePath);
      
      // Очищаем кэш для текущего пользователя чтобы перезагрузить новый аватар
      final currentUserId = await _getCurrentUserId();
      if (currentUserId != null && state.containsKey(currentUserId)) {
        final updatedState = Map<String, Uint8List>.from(state);
        updatedState.remove(currentUserId);
        state = updatedState;
      }
    } catch (e) {
      AppLogger.e('Failed to upload avatar', _tag, e);
      rethrow;
    }
  }
  
  /// Удалить аватар
  Future<void> deleteAvatar() async {
    try {
      await _avatarService.deleteAvatar();
      
      // Очищаем кэш для текущего пользователя
      final currentUserId = await _getCurrentUserId();
      if (currentUserId != null && state.containsKey(currentUserId)) {
        final updatedState = Map<String, Uint8List>.from(state);
        updatedState.remove(currentUserId);
        state = updatedState;
      }
    } catch (e) {
      AppLogger.e('Failed to delete avatar', _tag, e);
      rethrow;
    }
  }
  
  /// Предзагрузить аватары для списка пользователей
  Future<void> preloadAvatars(List<String> userIds) async {
    try {
      AppLogger.d('Preloading ${userIds.length} avatars', _tag);
      
      // Фильтруем только те, которых нет в кэше
      final toLoad = userIds.where((id) => !state.containsKey(id)).toList();
      
      if (toLoad.isEmpty) {
        AppLogger.d('All avatars already cached', _tag);
        return;
      }
      
      // Загружаем параллельно
      final futures = toLoad.map((userId) => getAvatar(userId));
      await Future.wait(futures, eagerError: false);
      
      AppLogger.d('Preloaded ${toLoad.length} avatars', _tag);
    } catch (e) {
      AppLogger.e('Failed to preload avatars', _tag, e);
    }
  }
  
  /// Очистить весь кэш
  void clearCache() {
    AppLogger.i('Clearing avatar cache', _tag);
    _avatarService.clearCache();
    state = {};
  }
  
  /// Получить текущий ID пользователя из storage
  Future<String?> _getCurrentUserId() async {
    try {
      // Используем публичный storage из AvatarService
      final storage = _avatarService.storage;
      final userJson = await storage.getUser();
      if (userJson != null) {
        final userData = Map<String, dynamic>.from(userJson as Map);
        return userData['id']?.toString() ?? userData['unique_id'];
      }
    } catch (e) {
      AppLogger.e('Failed to get current user ID', _tag, e);
    }
    return null;
  }
}

/// Provider для быстрого доступа к аватару текущего пользователя
final currentUserAvatarProvider = FutureProvider.autoDispose<Uint8List?>((ref) async {
  try {
    final storage = ref.watch(storageServiceProvider);
    final userJson = await storage.getUser();
    
    if (userJson != null) {
      final userData = Map<String, dynamic>.from(userJson as Map);
      final userId = userData['id']?.toString() ?? userData['unique_id'];
      
      if (userId != null) {
        final avatarCache = ref.watch(avatarCacheProvider.notifier);
        return await avatarCache.getAvatar(userId);
      }
    }
  } catch (e) {
    AppLogger.e('Failed to get current user avatar', 'AvatarProvider', e);
  }
  
  return null;
});

/// Provider для получения аватара конкретного пользователя
final userAvatarProvider = FutureProvider.autoDispose.family<Uint8List?, String>((ref, userId) async {
  try {
    final avatarCache = ref.watch(avatarCacheProvider.notifier);
    return await avatarCache.getAvatar(userId);
  } catch (e) {
    AppLogger.e('Failed to get user avatar: $userId', 'AvatarProvider', e);
    return null;
  }
});
