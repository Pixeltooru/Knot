import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/feed_provider.dart';
import '../../widgets/cached_avatar_image.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 500) {
      // Load more posts
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final feedState = ref.watch(feedProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Feed'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: feedState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : feedState.posts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.feed_outlined, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(
                        'No posts yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Follow users to see their posts',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(feedProvider.notifier).loadFeed(refresh: true),
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: feedState.posts.length,
                    itemBuilder: (context, index) {
                      final post = feedState.posts[index];
                      return FeedPostCard(post: post);
                    },
                  ),
                ),
        );
      },
    );
  }
}

class FeedPostCard extends ConsumerWidget {
  final dynamic post;

  const FeedPostCard({required this.post, super.key});

  /// Получить имя автора с fallback
  String _getAuthorName() {
    // Пробуем получить имя из author объекта
    if (post.author != null) {
      if (post.author.username != null && post.author.username.isNotEmpty) {
        return post.author.username;
      }
    }
    // Fallback на authorId
    return 'Пользователь #${post.authorId}';
  }

  /// Получить ID автора для аватарки
  String _getAuthorAvatarId() {
    if (post.author != null && post.author.avatarId != null) {
      return post.author.avatarId;
    }
    if (post.author != null && post.author.userId != null) {
      return post.author.userId.toString();
    }
    return post.authorId.toString();
  }

  /// Форматировать дату
  String _formatDate(DateTime? date) {
    if (date == null) return 'Недавно';
    
    final now = DateTime.now();
    final diff = now.difference(date);
    
    if (diff.inMinutes < 1) {
      return 'Только что';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} мин. назад';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} ч. назад';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} дн. назад';
    } else {
      return '${date.day}.${date.month.toString().padLeft(2, '0')}.${date.year}';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authorName = _getAuthorName();
    final authorAvatarId = _getAuthorAvatarId();
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with author info - кликабельный для перехода в профиль
            InkWell(
              onTap: () {
                // Переход в профиль автора
                final userId = post.author?.userId ?? post.authorId;
                context.push('/profile/$userId');
              },
              child: Row(
                children: [
                  CachedAvatarImage(
                    userId: authorAvatarId,
                    displayName: authorName,
                    radius: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authorName,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _formatDate(post.createdAt),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Меню поста
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, color: Colors.grey),
                    onSelected: (value) {
                      switch (value) {
                        case 'report':
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Жалоба отправлена')),
                          );
                          break;
                        case 'hide':
                          ref.read(feedProvider.notifier).hidePost(post.postId);
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'report',
                        child: Row(
                          children: [
                            Icon(Icons.flag_outlined, size: 20),
                            SizedBox(width: 8),
                            Text('Пожаловаться'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'hide',
                        child: Row(
                          children: [
                            Icon(Icons.visibility_off_outlined, size: 20),
                            SizedBox(width: 8),
                            Text('Скрыть'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Content
            Text(
              post.content,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),

            // Media if exists
            if (post.mediaIds.isNotEmpty)
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image, size: 48, color: Colors.grey),
                      const SizedBox(height: 8),
                      Text('${post.mediaIds.length} медиафайлов'),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // Stats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatItem(
                  icon: post.userLiked ? Icons.favorite : Icons.favorite_outline,
                  count: post.likesCount,
                  label: 'Лайки',
                  isActive: post.userLiked,
                ),
                _StatItem(
                  icon: post.userDisliked ? Icons.thumb_down : Icons.thumb_down_outlined,
                  count: post.dislikesCount,
                  label: 'Дизлайки',
                  isActive: post.userDisliked,
                ),
                _StatItem(
                  icon: Icons.comment_outlined,
                  count: post.commentsCount,
                  label: 'Комменты',
                ),
                _StatItem(
                  icon: post.userFavorited ? Icons.bookmark : Icons.bookmark_outline,
                  count: post.favoritesCount,
                  label: 'Сохранено',
                  isActive: post.userFavorited,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ActionButton(
                  icon: post.userLiked
                      ? Icons.favorite
                      : Icons.favorite_border,
                  label: 'Лайк',
                  onPressed: () {
                    if (post.userLiked) {
                      ref.read(feedProvider.notifier).unlikePost(post.postId);
                    } else {
                      ref.read(feedProvider.notifier).likePost(post.postId);
                    }
                  },
                  isActive: post.userLiked,
                  activeColor: Colors.red,
                ),
                _ActionButton(
                  icon: post.userDisliked
                      ? Icons.thumb_down
                      : Icons.thumb_down_outlined,
                  label: 'Дизлайк',
                  onPressed: () {
                    if (post.userDisliked) {
                      ref.read(feedProvider.notifier).undislikePost(post.postId);
                    } else {
                      ref.read(feedProvider.notifier).dislikePost(post.postId);
                    }
                  },
                  isActive: post.userDisliked,
                  activeColor: Colors.orange,
                ),
                _ActionButton(
                  icon: Icons.comment_outlined,
                  label: 'Коммент',
                  onPressed: () {
                    context.push('/post/${post.postId}/comments');
                  },
                ),
                _ActionButton(
                  icon: post.userFavorited
                      ? Icons.bookmark
                      : Icons.bookmark_outline,
                  label: 'Сохранить',
                  onPressed: () {
                    if (post.userFavorited) {
                      ref.read(feedProvider.notifier).unfavoritePost(post.postId);
                    } else {
                      ref.read(feedProvider.notifier).favoritePost(post.postId);
                    }
                  },
                  isActive: post.userFavorited,
                  activeColor: Colors.blue,
                ),
                _ActionButton(
                  icon: Icons.share_outlined,
                  label: 'Поделиться',
                  onPressed: () async {
                    await SharePlus.instance.share(
                      ShareParams(
                        text: '${post.content}\n\nПосмотреть в Knot Messenger',
                        subject: 'Пост от $authorName',
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final int count;
  final String label;
  final bool isActive;

  const _StatItem({
    required this.icon,
    required this.count,
    required this.label,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? Colors.blue : Colors.grey;
    return Column(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 4),
        Text(
          count > 999 ? '${(count / 1000).toStringAsFixed(1)}K' : '$count',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isActive;
  final Color activeColor;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isActive = false,
    this.activeColor = Colors.red,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? activeColor : Colors.grey;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: color,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontSize: 10,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
