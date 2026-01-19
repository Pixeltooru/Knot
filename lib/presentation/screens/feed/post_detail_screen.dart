import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/api.dart';
import '../../../core/utils/logger.dart';
import '../../providers/feed_provider.dart';
import '../../widgets/cached_avatar_image.dart';
import '../../../domain/models/feed/feed_post.dart';

/// Экран просмотра полного поста с комментариями
class PostDetailScreen extends ConsumerStatefulWidget {
  final String postId;

  const PostDetailScreen({
    required this.postId,
    super.key,
  });

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _commentController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    if (_commentController.text.trim().isEmpty) return;

    setState(() => _isSubmitting = true);

    try {
      // Отправляем комментарий через API
      final response = await apiManager.apiCore.dio.post(
        '/posts/${widget.postId}/comments',
        data: {
          'content': _commentController.text.trim(),
          'post_id': widget.postId,
        },
      );
      
      AppLogger.i('✅ Comment posted: ${response.data}', 'PostDetail');
      
      if (mounted) {
        _commentController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Комментарий добавлен')),
        );
        
        // Обновляем пост для отображения нового комментария
        ref.read(feedProvider.notifier).loadFeed(refresh: true);
      }
    } catch (e) {
      AppLogger.e('Failed to post comment: $e', 'PostDetail');
      if (mounted) {
        String errorMessage = 'Ошибка отправки комментария';
        if (e.toString().contains('401')) {
          errorMessage = 'Необходима авторизация';
        } else if (e.toString().contains('404')) {
          errorMessage = 'Пост не найден';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      }
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(feedProvider);
    final post = feedState.posts.where((p) => p.postId == widget.postId).firstOrNull;

    if (post == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Пост'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
        ),
        body: const Center(
          child: Text('Пост не найден'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Пост'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Пост
                  Card(
                    margin: const EdgeInsets.all(8),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Автор
                          Row(
                            children: [
                              CachedAvatarImage(
                                userId: post.authorId.toString(),
                                displayName: 'User ${post.authorId}',
                                radius: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'User ${post.authorId}',
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    Text(
                                      post.createdAt.toString().split('.')[0],
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                            ),
                        ],
                    ),
                    const SizedBox(height: 16),
                    
                    // Контент
                    Text(
                      post.content,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    
                    // Статистика
                    Row(
                      children: [
                        // Лайки
                        InkWell(
                          onTap: () => _handleLike(post),
                          child: Row(
                            children: [
                              Icon(
                                post.userLiked ? Icons.favorite : Icons.favorite_border,
                                size: 16,
                                color: post.userLiked ? Colors.red : Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text('${post.likesCount}'),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        
                        // Комментарии
                        InkWell(
                          onTap: () {
                            // Прокручиваем к комментариям
                            _scrollToComments();
                          },
                          child: Row(
                            children: [
                              Icon(Icons.comment, size: 16, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text('${post.commentsCount}'),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        
                        // Сохранение
                        InkWell(
                          onTap: () => _handleFavorite(post),
                          child: Row(
                            children: [
                              Icon(
                                post.userFavorited ? Icons.bookmark : Icons.bookmark_border,
                                size: 16,
                                color: post.userFavorited ? Colors.blue : Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text('${post.favoritesCount}'),
                            ],
                          ),
                        ),
                      ],
                    ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Заголовок комментариев
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Комментарии (${post.commentsCount})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  
                  // Список комментариев (заглушка)
                  if (post.commentsCount == 0)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'Пока нет комментариев.\nБудьте первым!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: post.commentsCount > 10 ? 10 : post.commentsCount,
                      itemBuilder: (context, index) {
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text('U${index + 1}'),
                          ),
                          title: Text('User ${index + 1}'),
                          subtitle: Text('Комментарий #${index + 1}'),
                          trailing: Text('${index + 1}ч'),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          
          // Поле ввода комментария
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: 'Написать комментарий...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                      maxLines: null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _isSubmitting ? null : _submitComment,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Обработка лайка поста
  Future<void> _handleLike(FeedPost post) async {
    try {
      await apiManager.apiCore.dio.post(
        '/posts/${post.postId}/like',
        data: {'post_id': post.postId},
      );
      
      AppLogger.i('✅ Post liked: ${post.postId}', 'PostDetail');
      
      // Обновляем состояние поста
      // Временно просто перезагружаем ленту
      ref.read(feedProvider.notifier).loadFeed(refresh: true);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(post.userLiked ? 'Лайк удален' : 'Пост понравился')),
        );
      }
    } catch (e) {
      AppLogger.e('Failed to like post: $e', 'PostDetail');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка при лайке')),
        );
      }
    }
  }

  /// Обработка добавления поста в избранное
  Future<void> _handleFavorite(FeedPost post) async {
    try {
      await apiManager.apiCore.dio.post(
        '/posts/${post.postId}/favorite',
        data: {'post_id': post.postId},
      );
      
      AppLogger.i('✅ Post favorited: ${post.postId}', 'PostDetail');
      
      // Обновляем состояние поста
      // Временно просто перезагружаем ленту
      ref.read(feedProvider.notifier).loadFeed(refresh: true);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(post.userFavorited ? 'Удалено из избранного' : 'Добавлено в избранное')),
        );
      }
    } catch (e) {
      AppLogger.e('Failed to favorite post: $e', 'PostDetail');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка при добавлении в избранное')),
        );
      }
    }
  }

  /// Прокрутка к комментариям
  void _scrollToComments() {
    // Прокручиваем к заголовку комментариев (примерная позиция)
    // В реальной реализации нужно использовать ScrollController для точной прокрутки
    _scrollController.animateTo(
      400.0, // Примерная позиция заголовка комментариев
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }
}
