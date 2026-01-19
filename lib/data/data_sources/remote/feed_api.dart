import 'dart:io';
import 'package:dio/dio.dart';
import 'package:knot/domain/models/feed/feed_post.dart';
import 'package:knot/domain/models/feed/feed_comment.dart';
import 'package:knot/domain/models/feed/user_profile.dart';
import 'package:knot/domain/models/feed/feed_media.dart';
import '../../../core/utils/logger.dart';

/// API сервис для работы с Feed (посты, комментарии, профили)
class FeedApi {
  final Dio dio;

  FeedApi({required this.dio});

  // ============================================================================
  // POST INITIALIZATION & MEDIA UPLOAD
  // ============================================================================

  /// Инициализирует создание нового поста и возвращает временный post_id
  Future<Map<String, dynamic>> initPost() async {
    final response = await dio.post('/feed/posts/initid');
    return response.data;
  }

  /// ✅ ИСПРАВЛЕНО: Загружает медиафайл (пока без шифрования - будет добавлено позже)
  Future<FeedMedia> uploadMedia(String filePath, {String? postId}) async {
    try {
      AppLogger.i('📤 Uploading media: $filePath', 'FeedApi');
      
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('File not found: $filePath');
      }
      
      final fileName = file.path.split('/').last;
      
      // Определяем MIME тип
      String mimeType = 'application/octet-stream';
      if (fileName.toLowerCase().endsWith('.jpg') || fileName.toLowerCase().endsWith('.jpeg')) {
        mimeType = 'image/jpeg';
      } else if (fileName.toLowerCase().endsWith('.png')) {
        mimeType = 'image/png';
      } else if (fileName.toLowerCase().endsWith('.mp4')) {
        mimeType = 'video/mp4';
      } else if (fileName.toLowerCase().endsWith('.webp')) {
        mimeType = 'image/webp';
      }
      
      final multipartFile = MultipartFile.fromFileSync(
        filePath,
        filename: fileName,
        contentType: DioMediaType.parse(mimeType),
      );
      
      final formData = FormData.fromMap({
        'file': multipartFile,
        if (postId != null) 'post_id': postId,
      });

      final response = await dio.post(
        '/feed/media/upload',
        data: formData,
      );

      AppLogger.i('✅ Media uploaded successfully', 'FeedApi');
      return FeedMedia.fromJson(response.data);
      
    } catch (e) {
      AppLogger.e('❌ Media upload failed', 'FeedApi', e);
      rethrow;
    }
  }

  // ============================================================================
  // POSTS - CRUD
  // ============================================================================

  /// Создает новый пост
  Future<FeedPost> createPost({
    String? postId,
    required String content,
    List<String> mediaIds = const [],
  }) async {
    final response = await dio.post(
      '/feed/posts',
      data: {
        'post_id': postId,
        'content': content,
        'media_ids': mediaIds,
      },
    );

    return FeedPost.fromJson(response.data);
  }

  /// Получает ленту постов с пагинацией
  Future<Map<String, dynamic>> getFeed({
    int page = 1,
    int size = 20,
  }) async {
    final response = await dio.get(
      '/feed/posts',
      queryParameters: {
        'page': page,
        'size': size,
      },
    );

    return response.data;
  }

  /// Получает конкретный пост по ID
  Future<FeedPost> getPost(String postId) async {
    final response = await dio.get('/feed/posts/$postId');
    return FeedPost.fromJson(response.data);
  }

  /// Обновляет пост (только для автора)
  Future<FeedPost> updatePost(
    String postId, {
    String? content,
    List<String>? mediaIds,
  }) async {
    final response = await dio.put(
      '/feed/posts/$postId',
      data: {
        if (content != null) 'content': content,
        if (mediaIds != null) 'media_ids': mediaIds,
      },
    );

    return FeedPost.fromJson(response.data);
  }

  /// Удаляет пост (только для автора)
  Future<void> deletePost(String postId) async {
    await dio.delete('/feed/posts/$postId');
  }

  // ============================================================================
  // REACTIONS
  // ============================================================================

  /// Лайкает пост
  Future<void> likePost(String postId) async {
    await dio.put('/feed/posts/$postId/like');
  }

  /// Убирает лайк с поста
  Future<void> unlikePost(String postId) async {
    await dio.delete('/feed/posts/$postId/like');
  }

  /// Дизлайкает пост
  Future<void> dislikePost(String postId) async {
    await dio.put('/feed/posts/$postId/dislike');
  }

  /// Убирает дизлайк с поста
  Future<void> undislikePost(String postId) async {
    await dio.delete('/feed/posts/$postId/dislike');
  }

  /// Добавляет пост в избранное
  Future<void> favoritePost(String postId) async {
    await dio.put('/feed/posts/$postId/favorite');
  }

  /// Убирает пост из избранного
  Future<void> unfavoritePost(String postId) async {
    await dio.delete('/feed/posts/$postId/favorite');
  }

  /// Скрывает пост из ленты
  Future<void> hidePost(String postId) async {
    await dio.post('/feed/posts/$postId/hide');
  }

  // ============================================================================
  // COMMENTS
  // ============================================================================

  /// Получает комментарии к посту
  Future<Map<String, dynamic>> getComments(
    String postId, {
    int page = 1,
    int size = 20,
  }) async {
    final response = await dio.get(
      '/feed/posts/$postId/comments',
      queryParameters: {
        'page': page,
        'size': size,
      },
    );

    return response.data;
  }

  /// Создает комментарий к посту
  Future<FeedComment> createComment(
    String postId, {
    required String content,
    String? replyToId,
  }) async {
    final response = await dio.post(
      '/feed/posts/$postId/comments',
      data: {
        'content': content,
        if (replyToId != null) 'reply_to_id': replyToId,
      },
    );

    return FeedComment.fromJson(response.data);
  }

  /// Удаляет комментарий (только для автора)
  Future<void> deleteComment(String postId, String commentId) async {
    await dio.delete('/feed/posts/$postId/comments/$commentId');
  }

  /// Лайкает комментарий
  Future<void> likeComment(String commentId) async {
    await dio.put('/feed/comments/$commentId/like');
  }

  /// Убирает лайк с комментария
  Future<void> unlikeComment(String commentId) async {
    await dio.delete('/feed/comments/$commentId/like');
  }

  // ============================================================================
  // REPORTS
  // ============================================================================

  /// Отправляет жалобу на пост
  Future<Map<String, dynamic>> reportPost(
    String postId, {
    required String reason,
    String? description,
  }) async {
    final response = await dio.post(
      '/feed/posts/$postId/report',
      data: {
        'reason': reason,
        if (description != null) 'description': description,
      },
    );

    return response.data;
  }

  /// Отправляет жалобу на комментарий
  Future<Map<String, dynamic>> reportComment(
    String commentId, {
    required String reason,
    String? description,
  }) async {
    final response = await dio.post(
      '/feed/comments/$commentId/report',
      data: {
        'reason': reason,
        if (description != null) 'description': description,
      },
    );

    return response.data;
  }

  // ============================================================================
  // USER PROFILES
  // ============================================================================

  /// Получает профиль пользователя
  Future<UserProfile> getUserProfile(int userId) async {
    final response = await dio.get('/users/$userId/profile');
    return UserProfile.fromJson(response.data);
  }

  /// Получает свой профиль
  Future<UserProfile> getMyProfile() async {
    final response = await dio.get('/users/me/profile');
    return UserProfile.fromJson(response.data);
  }

  /// Обновляет свой профиль
  Future<UserProfile> updateMyProfile({
    String? bio,
    String? website,
    String? location,
    bool? isPrivate,
    bool? allowComments,
  }) async {
    final response = await dio.put(
      '/users/me/profile',
      data: {
        if (bio != null) 'bio': bio,
        if (website != null) 'website': website,
        if (location != null) 'location': location,
        if (isPrivate != null) 'is_private': isPrivate,
        if (allowComments != null) 'allow_comments': allowComments,
      },
    );

    return UserProfile.fromJson(response.data);
  }

  // ============================================================================
  // FOLLOW/UNFOLLOW
  // ============================================================================

  /// Подписывается на пользователя
  Future<Map<String, dynamic>> followUser(int userId) async {
    final response = await dio.put('/users/$userId/follow');
    return response.data;
  }

  /// Отписывается от пользователя
  Future<Map<String, dynamic>> unfollowUser(int userId) async {
    final response = await dio.delete('/users/$userId/follow');
    return response.data;
  }

  /// Получает список подписчиков пользователя
  Future<Map<String, dynamic>> getFollowers(
    int userId, {
    int page = 1,
    int size = 20,
  }) async {
    final response = await dio.get(
      '/users/$userId/followers',
      queryParameters: {
        'page': page,
        'size': size,
      },
    );

    return response.data;
  }

  /// Получает список подписок пользователя
  Future<Map<String, dynamic>> getFollowing(
    int userId, {
    int page = 1,
    int size = 20,
  }) async {
    final response = await dio.get(
      '/users/$userId/following',
      queryParameters: {
        'page': page,
        'size': size,
      },
    );

    return response.data;
  }

  // ============================================================================
  // USER POSTS & FAVORITES
  // ============================================================================

  /// Получает все посты пользователя
  Future<Map<String, dynamic>> getUserPosts(
    int userId, {
    int page = 1,
    int size = 20,
  }) async {
    final response = await dio.get(
      '/users/$userId/posts',
      queryParameters: {
        'page': page,
        'size': size,
      },
    );

    return response.data;
  }

  /// Получает избранные посты текущего пользователя
  Future<Map<String, dynamic>> getMyFavorites({
    int page = 1,
    int size = 20,
  }) async {
    final response = await dio.get(
      '/users/me/favorites',
      queryParameters: {
        'page': page,
        'size': size,
      },
    );

    return response.data;
  }

  /// Отмечает всю ленту как прочитанную
  Future<void> markFeedAsRead() async {
    await dio.post('/feed/posts/mark-read');
  }
}
