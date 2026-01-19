import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:dio/dio.dart';
import '../../data/data_sources/remote/feed_api.dart';
import '../../domain/models/feed/feed_post.dart';
import '../../domain/models/feed/feed_comment.dart';
import '../../domain/models/feed/user_profile.dart';
import '../../domain/models/feed/feed_media.dart';
import '../../core/api/api_config.dart';
import '../../core/services/auth_token_manager.dart';
import '../../core/utils/logger.dart';

// ignore_for_file: unused_import

part 'feed_provider.freezed.dart';

@freezed
class FeedState with _$FeedState {
  const factory FeedState({
    @Default([]) List<FeedPost> posts,
    @Default(true) bool isLoading,
    @Default(false) bool isLoadingMore,
    @Default(1) int currentPage,
    @Default(20) int pageSize,
    @Default(false) bool hasMore,
    String? error,
  }) = _FeedState;
}

class FeedNotifier extends StateNotifier<FeedState> {
  final FeedApi feedApi;

  FeedNotifier({required this.feedApi}) : super(const FeedState()) {
    loadFeed();
  }

  /// Загружает ленту постов
  Future<void> loadFeed({bool refresh = false}) async {
    if (refresh) {
      state = state.copyWith(currentPage: 1, posts: []);
    }

    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await feedApi.getFeed(
        page: state.currentPage,
        size: state.pageSize,
      );

      final posts = (response['posts'] as List)
          .map((p) => FeedPost.fromJson(p as Map<String, dynamic>))
          .toList();

      final total = response['total'] as int;
      final hasMore = (state.currentPage * state.pageSize) < total;

      state = state.copyWith(
        posts: refresh ? posts : [...state.posts, ...posts],
        isLoading: false,
        hasMore: hasMore,
      );
    } catch (e) {
      AppLogger.e('Failed to load feed: $e', 'Feed');
      state = state.copyWith(
        isLoading: false,
        error: 'Не удалось загрузить ленту',
      );
    }
  }

  /// Загружает следующую страницу постов
  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore) return;

    state = state.copyWith(isLoadingMore: true);

    try {
      final nextPage = state.currentPage + 1;
      final response = await feedApi.getFeed(
        page: nextPage,
        size: state.pageSize,
      );

      final posts = (response['posts'] as List)
          .map((p) => FeedPost.fromJson(p as Map<String, dynamic>))
          .toList();

      final total = response['total'] as int;
      final hasMore = (nextPage * state.pageSize) < total;

      state = state.copyWith(
        posts: [...state.posts, ...posts],
        currentPage: nextPage,
        isLoadingMore: false,
        hasMore: hasMore,
      );
    } catch (e) {
      AppLogger.e('Failed to load more posts: $e', 'Feed');
      state = state.copyWith(isLoadingMore: false);
    }
  }

  /// Создает новый пост
  Future<void> createPost({
    required String content,
    List<String> mediaIds = const [],
  }) async {
    try {
      final post = await feedApi.createPost(
        content: content,
        mediaIds: mediaIds,
      );

      state = state.copyWith(
        posts: [post, ...state.posts],
      );

      AppLogger.i('Post created: ${post.postId}', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to create post: $e', 'Feed');
      rethrow;
    }
  }

  /// Обновляет пост
  Future<void> updatePost(
    String postId, {
    String? content,
    List<String>? mediaIds,
  }) async {
    try {
      final updatedPost = await feedApi.updatePost(
        postId,
        content: content,
        mediaIds: mediaIds,
      );

      final posts = state.posts.map((p) {
        return p.postId == postId ? updatedPost : p;
      }).toList();

      state = state.copyWith(posts: posts);
      AppLogger.i('Post updated: $postId', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to update post: $e', 'Feed');
      rethrow;
    }
  }

  /// Удаляет пост
  Future<void> deletePost(String postId) async {
    try {
      await feedApi.deletePost(postId);

      final posts = state.posts.where((p) => p.postId != postId).toList();
      state = state.copyWith(posts: posts);

      AppLogger.i('Post deleted: $postId', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to delete post: $e', 'Feed');
      rethrow;
    }
  }

  /// Лайкает пост
  Future<void> likePost(String postId) async {
    // Оптимистичное обновление UI
    final originalPosts = state.posts;
    final posts = state.posts.map((p) {
      if (p.postId == postId) {
        return p.copyWith(
          userLiked: true,
          likesCount: p.likesCount + 1,
          // Если был дизлайк - убираем его
          userDisliked: false,
          dislikesCount: p.userDisliked ? p.dislikesCount - 1 : p.dislikesCount,
        );
      }
      return p;
    }).toList();
    state = state.copyWith(posts: posts);

    try {
      await feedApi.likePost(postId);
    } catch (e) {
      // Откатываем изменения при ошибке
      state = state.copyWith(posts: originalPosts);
      AppLogger.e('Failed to like post: $e', 'Feed');
    }
  }

  /// Убирает лайк с поста
  Future<void> unlikePost(String postId) async {
    // Оптимистичное обновление UI
    final originalPosts = state.posts;
    final posts = state.posts.map((p) {
      if (p.postId == postId) {
        return p.copyWith(
          userLiked: false,
          likesCount: p.likesCount - 1,
        );
      }
      return p;
    }).toList();
    state = state.copyWith(posts: posts);

    try {
      await feedApi.unlikePost(postId);
    } catch (e) {
      // Откатываем изменения при ошибке
      state = state.copyWith(posts: originalPosts);
      AppLogger.e('Failed to unlike post: $e', 'Feed');
    }
  }

  /// Дизлайкает пост
  Future<void> dislikePost(String postId) async {
    // Оптимистичное обновление UI
    final originalPosts = state.posts;
    final posts = state.posts.map((p) {
      if (p.postId == postId) {
        return p.copyWith(
          userDisliked: true,
          dislikesCount: p.dislikesCount + 1,
          // Если был лайк - убираем его
          userLiked: false,
          likesCount: p.userLiked ? p.likesCount - 1 : p.likesCount,
        );
      }
      return p;
    }).toList();
    state = state.copyWith(posts: posts);

    try {
      await feedApi.dislikePost(postId);
    } catch (e) {
      // Откатываем изменения при ошибке
      state = state.copyWith(posts: originalPosts);
      AppLogger.e('Failed to dislike post: $e', 'Feed');
    }
  }

  /// Убирает дизлайк с поста
  Future<void> undislikePost(String postId) async {
    // Оптимистичное обновление UI
    final originalPosts = state.posts;
    final posts = state.posts.map((p) {
      if (p.postId == postId) {
        return p.copyWith(
          userDisliked: false,
          dislikesCount: p.dislikesCount - 1,
        );
      }
      return p;
    }).toList();
    state = state.copyWith(posts: posts);

    try {
      await feedApi.undislikePost(postId);
    } catch (e) {
      // Откатываем изменения при ошибке
      state = state.copyWith(posts: originalPosts);
      AppLogger.e('Failed to undislike post: $e', 'Feed');
    }
  }

  /// Добавляет пост в избранное
  Future<void> favoritePost(String postId) async {
    // Оптимистичное обновление UI
    final originalPosts = state.posts;
    final posts = state.posts.map((p) {
      if (p.postId == postId) {
        return p.copyWith(
          userFavorited: true,
          favoritesCount: p.favoritesCount + 1,
        );
      }
      return p;
    }).toList();
    state = state.copyWith(posts: posts);

    try {
      await feedApi.favoritePost(postId);
    } catch (e) {
      // Откатываем изменения при ошибке
      state = state.copyWith(posts: originalPosts);
      AppLogger.e('Failed to favorite post: $e', 'Feed');
    }
  }

  /// Убирает пост из избранного
  Future<void> unfavoritePost(String postId) async {
    // Оптимистичное обновление UI
    final originalPosts = state.posts;
    final posts = state.posts.map((p) {
      if (p.postId == postId) {
        return p.copyWith(
          userFavorited: false,
          favoritesCount: p.favoritesCount - 1,
        );
      }
      return p;
    }).toList();
    state = state.copyWith(posts: posts);

    try {
      await feedApi.unfavoritePost(postId);
    } catch (e) {
      // Откатываем изменения при ошибке
      state = state.copyWith(posts: originalPosts);
      AppLogger.e('Failed to unfavorite post: $e', 'Feed');
    }
  }

  /// Скрывает пост из ленты
  Future<void> hidePost(String postId) async {
    try {
      await feedApi.hidePost(postId);

      final posts = state.posts.where((p) => p.postId != postId).toList();
      state = state.copyWith(posts: posts);

      AppLogger.i('Post hidden: $postId', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to hide post: $e', 'Feed');
    }
  }

  // ==================== КОММЕНТАРИИ ====================

  /// Загружает комментарии к посту
  Future<List<FeedComment>> loadComments(String postId) async {
    try {
      final response = await feedApi.getComments(postId);
      final comments = (response['comments'] as List)
          .map((c) => FeedComment.fromJson(c as Map<String, dynamic>))
          .toList();
      return comments;
    } catch (e) {
      AppLogger.e('Failed to load comments: $e', 'Feed');
      return [];
    }
  }

  /// Создает комментарий к посту
  Future<FeedComment?> createComment(
    String postId,
    String content, {
    String? replyToId,
  }) async {
    try {
      final comment = await feedApi.createComment(
        postId,
        content: content,
        replyToId: replyToId,
      );

      // Обновляем счетчик комментариев в посте
      final posts = state.posts.map((p) {
        if (p.postId == postId) {
          return p.copyWith(commentsCount: p.commentsCount + 1);
        }
        return p;
      }).toList();
      state = state.copyWith(posts: posts);

      AppLogger.i('Comment created for post: $postId', 'Feed');
      return comment;
    } catch (e) {
      AppLogger.e('Failed to create comment: $e', 'Feed');
      return null;
    }
  }

  /// Удаляет комментарий
  Future<void> deleteComment(String postId, String commentId) async {
    try {
      await feedApi.deleteComment(postId, commentId);

      // Обновляем счетчик комментариев в посте
      final posts = state.posts.map((p) {
        if (p.postId == postId) {
          return p.copyWith(commentsCount: p.commentsCount - 1);
        }
        return p;
      }).toList();
      state = state.copyWith(posts: posts);

      AppLogger.i('Comment deleted: $commentId', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to delete comment: $e', 'Feed');
    }
  }

  /// Лайкает комментарий
  Future<void> likeComment(String commentId) async {
    try {
      await feedApi.likeComment(commentId);
    } catch (e) {
      AppLogger.e('Failed to like comment: $e', 'Feed');
    }
  }

  /// Убирает лайк с комментария
  Future<void> unlikeComment(String commentId) async {
    try {
      await feedApi.unlikeComment(commentId);
    } catch (e) {
      AppLogger.e('Failed to unlike comment: $e', 'Feed');
    }
  }

  // ==================== ПРОФИЛИ ====================

  /// Получает профиль пользователя
  Future<UserProfile?> getUserProfile(int userId) async {
    try {
      final profile = await feedApi.getUserProfile(userId);
      return profile;
    } catch (e) {
      AppLogger.e('Failed to get user profile: $e', 'Feed');
      return null;
    }
  }

  /// Получает свой профиль
  Future<UserProfile?> getMyProfile() async {
    try {
      final profile = await feedApi.getMyProfile();
      return profile;
    } catch (e) {
      AppLogger.e('Failed to get my profile: $e', 'Feed');
      return null;
    }
  }

  /// Обновляет свой профиль
  Future<UserProfile?> updateMyProfile({
    String? bio,
    String? website,
    String? location,
    bool? isPrivate,
    bool? allowComments,
  }) async {
    try {
      final profile = await feedApi.updateMyProfile(
        bio: bio,
        website: website,
        location: location,
        isPrivate: isPrivate,
        allowComments: allowComments,
      );
      return profile;
    } catch (e) {
      AppLogger.e('Failed to update my profile: $e', 'Feed');
      return null;
    }
  }

  /// Подписывается на пользователя
  Future<void> followUser(int userId) async {
    try {
      await feedApi.followUser(userId);
      AppLogger.i('Followed user: $userId', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to follow user: $e', 'Feed');
    }
  }

  /// Отписывается от пользователя
  Future<void> unfollowUser(int userId) async {
    try {
      await feedApi.unfollowUser(userId);
      AppLogger.i('Unfollowed user: $userId', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to unfollow user: $e', 'Feed');
    }
  }

  /// Получает подписчиков пользователя
  Future<List<UserProfile>> getFollowers(int userId) async {
    try {
      final response = await feedApi.getFollowers(userId);
      final followers = (response['followers'] as List)
          .map((f) => UserProfile.fromJson(f as Map<String, dynamic>))
          .toList();
      return followers;
    } catch (e) {
      AppLogger.e('Failed to get followers: $e', 'Feed');
      return [];
    }
  }

  /// Получает подписки пользователя
  Future<List<UserProfile>> getFollowing(int userId) async {
    try {
      final response = await feedApi.getFollowing(userId);
      final following = (response['following'] as List)
          .map((f) => UserProfile.fromJson(f as Map<String, dynamic>))
          .toList();
      return following;
    } catch (e) {
      AppLogger.e('Failed to get following: $e', 'Feed');
      return [];
    }
  }

  // ==================== ПОСТЫ ПОЛЬЗОВАТЕЛЯ ====================

  /// Загружает посты пользователя
  Future<List<FeedPost>> loadUserPosts(int userId) async {
    try {
      final response = await feedApi.getUserPosts(userId);
      final posts = (response['posts'] as List)
          .map((p) => FeedPost.fromJson(p as Map<String, dynamic>))
          .toList();
      return posts;
    } catch (e) {
      AppLogger.e('Failed to load user posts: $e', 'Feed');
      return [];
    }
  }

  /// Получает один пост по ID
  Future<FeedPost?> getPost(String postId) async {
    try {
      final post = await feedApi.getPost(postId);
      return post;
    } catch (e) {
      AppLogger.e('Failed to get post: $e', 'Feed');
      return null;
    }
  }

  // ==================== ИЗБРАННОЕ ====================

  /// Загружает избранные посты
  Future<List<FeedPost>> loadFavorites() async {
    try {
      final response = await feedApi.getMyFavorites();
      final posts = (response['posts'] as List)
          .map((p) => FeedPost.fromJson(p as Map<String, dynamic>))
          .toList();
      return posts;
    } catch (e) {
      AppLogger.e('Failed to load favorites: $e', 'Feed');
      return [];
    }
  }

  // ==================== МЕДИА ====================

  /// Инициализирует загрузку поста (получает upload URL)
  Future<Map<String, dynamic>?> initPost() async {
    try {
      return await feedApi.initPost();
    } catch (e) {
      AppLogger.e('Failed to init post: $e', 'Feed');
      return null;
    }
  }

  /// Загружает медиа файл
  Future<FeedMedia?> uploadMedia(String filePath, {String? postId}) async {
    try {
      return await feedApi.uploadMedia(filePath, postId: postId);
    } catch (e) {
      AppLogger.e('Failed to upload media: $e', 'Feed');
      return null;
    }
  }

  // ==================== ЖАЛОБЫ ====================

  /// Отправляет жалобу на пост
  Future<void> reportPost(
    String postId, {
    required String reason,
    String? description,
  }) async {
    try {
      await feedApi.reportPost(postId, reason: reason, description: description);
      AppLogger.i('Post reported: $postId', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to report post: $e', 'Feed');
    }
  }

  /// Отправляет жалобу на комментарий
  Future<void> reportComment(
    String commentId, {
    required String reason,
    String? description,
  }) async {
    try {
      await feedApi.reportComment(commentId, reason: reason, description: description);
      AppLogger.i('Comment reported: $commentId', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to report comment: $e', 'Feed');
    }
  }

  // ==================== ПРОЧЕЕ ====================

  /// Отмечает ленту как прочитанную
  Future<void> markFeedAsRead() async {
    try {
      await feedApi.markFeedAsRead();
      AppLogger.i('Feed marked as read', 'Feed');
    } catch (e) {
      AppLogger.e('Failed to mark feed as read: $e', 'Feed');
    }
  }
}

final feedApiProvider = Provider<FeedApi>((ref) {
  // Используем Dio с правильной конфигурацией из ApiConfig
  final dio = Dio();
  
  dio.options = BaseOptions(
    baseUrl: ApiConfig.baseUrl,
    connectTimeout: ApiConfig.connectTimeout,
    receiveTimeout: ApiConfig.receiveTimeout,
    sendTimeout: ApiConfig.sendTimeout,
    contentType: 'application/json',
    headers: {
      'Accept': 'application/json',
    },
  );
  
  // Добавляем interceptor для авторизации
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        // Получаем токен перед каждым запросом
        final tokenManager = AuthTokenManager();
        final token = tokenManager.getToken();
        
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        
        return handler.next(options);
      },
    ),
  );
  
  return FeedApi(dio: dio);
});

final feedProvider = StateNotifierProvider<FeedNotifier, FeedState>((ref) {
  final feedApi = ref.watch(feedApiProvider);
  return FeedNotifier(feedApi: feedApi);
});
