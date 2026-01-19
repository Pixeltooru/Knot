import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../controllers/home_controller.dart';
import '../../providers/contact_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/telegram_chat_tile.dart';
import '../../widgets/telegram_contact_tile.dart';
import '../../widgets/subscription_request_card.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/chat_model.dart';

// Feed модель
class FeedPost {
  final int id;
  final String username;
  final String title;
  final String description;
  final String avatar;
  final DateTime timestamp;
  int likes;
  final int comments;
  final int shares;
  final String? imageUrl;
  final String category;
  bool likedByUser;

  FeedPost({
    required this.id,
    required this.username,
    required this.title,
    required this.description,
    required this.avatar,
    required this.timestamp,
    required this.likes,
    required this.comments,
    required this.shares,
    this.imageUrl,
    required this.category,
    this.likedByUser = false,
  });
  
  String get timeAgo => timeago.format(timestamp, locale: 'ru');
}

/// ✨ Главный экран приложения - Telegram-like дизайн с красивым UI
class TelegramMainScreen extends ConsumerStatefulWidget {
  const TelegramMainScreen({super.key});

  @override
  ConsumerState<TelegramMainScreen> createState() => _TelegramMainScreenState();
}

class _TelegramMainScreenState extends ConsumerState<TelegramMainScreen> with SingleTickerProviderStateMixin {
  bool _isSearching = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  late TabController _tabController;
  
  // Индекс вкладки ленты для deep link (бывшая музыка)
  static const int feedTabIndex = 2;
  
  // Feed posts list
  late List<FeedPost> feedPosts;
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initializeFeedPosts();
  }
  
  void _initializeFeedPosts() {
    final now = DateTime.now();
    feedPosts = [
      FeedPost(
        id: 1,
        username: 'Иван Петров',
        title: 'Путешествие в горы',
        description: 'Отличный день для путешествия! 🌍 Природа просто потрясающая, рекомендую всем посетить это место.',
        avatar: '🏔️',
        timestamp: now,
        likes: 234,
        comments: 45,
        shares: 12,
        category: 'Путешествия',
      ),
      FeedPost(
        id: 2,
        username: 'Мария Сидорова',
        title: 'Новый проект запущен',
        description: 'Новый проект запущен успешно! 🚀 Спасибо всей команде за отличную работу и поддержку.',
        avatar: '💼',
        timestamp: now.subtract(const Duration(hours: 2)),
        likes: 567,
        comments: 89,
        shares: 34,
        category: 'Работа',
      ),
      FeedPost(
        id: 3,
        username: 'Алексей Иванов',
        title: 'Выходной день',
        description: 'Вот и закончилась неделя! Пора отдыхать 😴 Планирую провести выходные с семьей.',
        avatar: '😴',
        timestamp: now.subtract(const Duration(hours: 5)),
        likes: 123,
        comments: 23,
        shares: 5,
        category: 'Личное',
      ),
      FeedPost(
        id: 4,
        username: 'Елена Смирнова',
        title: 'Обновление приложения',
        description: 'Обновление приложения выпущено! Проверьте новые функции в App Store и Google Play.',
        avatar: '📱',
        timestamp: now.subtract(const Duration(days: 1)),
        likes: 890,
        comments: 156,
        shares: 78,
        category: 'Технология',
      ),
      FeedPost(
        id: 5,
        username: 'Дмитрий Козлов',
        title: 'Новая статья опубликована',
        description: 'Опубликовал новую статью о Flutter разработке. Надеюсь она будет полезна для начинающих разработчиков.',
        avatar: '📝',
        timestamp: now.subtract(const Duration(days: 3)),
        likes: 456,
        comments: 78,
        shares: 45,
        category: 'Разработка',
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this); // 3 вкладки: Чаты, Контакты, Лента
    _tabController.addListener(() {
      setState(() {}); // Обновляем заголовок при смене вкладки
    });
    
    // Socket.IO конфиг доступен через: SocketConfig.production() или SocketConfig.development()
    // Смотри: lib/core/socket/socket_config.dart
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }
  
  /// Открыть вкладку ленты (для deep link)
  void openFeedTab() {
    _tabController.animateTo(feedTabIndex);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final controller = HomeController(ref, context);
    try {
      await controller.loadInitialData();
    } catch (e) {
      AppLogger.e('Failed to load initial data', 'MainScreen', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = HomeController(ref, context);
    final contactsState = ref.watch(contactsProvider);
    final authState = ref.watch(authProvider);
    
    final combinedList = _searchQuery.isEmpty
        ? controller.getCombinedList()
        : controller.search(_searchQuery);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: _buildAppBar(context, authState),
      body: _isSearching 
          ? _buildSearchResults(combinedList)
          : _buildMainContent(combinedList, contactsState, contactsState),
      floatingActionButton: _buildFAB(),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, dynamic authState) {
    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Theme.of(context).colorScheme.surface,
      automaticallyImplyLeading: false,
      title: _isSearching
          ? _buildSearchField(context)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getTabTitle(),
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                // 📊 Строка состояния под заголовком
                _buildStatusLine(),
              ],
            ),
      actions: [
        if (!_isSearching)
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.search, color: Theme.of(context).colorScheme.primary, size: 20),
            ),
            onPressed: () {
              setState(() => _isSearching = true);
            },
          ),
        if (!_isSearching)
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.settings, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 20),
            ),
            onPressed: () => context.push('/settings'),
          ),
        if (!_isSearching)
          GestureDetector(
            onTap: () => context.push('/profile'),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _getAvatarColor(authState.user?.uniqueId),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  (authState.user?.displayName ?? 'U')[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        if (_isSearching)
          IconButton(
            icon: Icon(Icons.close, color: Theme.of(context).colorScheme.onSurface),
            onPressed: () {
              setState(() {
                _isSearching = false;
                _searchQuery = '';
                _searchController.clear();
              });
            },
          ),
      ],
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'Поиск чатов и контактов...',
          border: InputBorder.none,
          prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 20),
          hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16),
        onChanged: (value) {
          setState(() => _searchQuery = value);
        },
      ),
    );
  }

  Widget _buildMainContent(List<dynamic> combinedList, dynamic contactsState, dynamic chatsState) {
    return Column(
      children: [
        // 🔔 Входящие запросы на подписку
        const SubscriptionRequestsList(),
        
        // Красивые табы
        Container(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabController,
            labelColor: Theme.of(context).colorScheme.primary,
            unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
            indicatorColor: Theme.of(context).colorScheme.primary,
            indicatorWeight: 3,
            indicatorSize: TabBarIndicatorSize.label,
            isScrollable: false, // Не прокручиваемые вкладки для 3 элементов
            labelStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            tabs: const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                child: Text('Чаты'),
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                child: Text('Контакты'),
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                child: Text('Лента'),
              ),
            ],
          ),
        ),
        
        // Содержимое вкладок
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Вкладка "Чаты"
              _buildChatsList(combinedList),
              
              // Вкладка "Контакты"
              _buildContactsList(contactsState),
              
              // Вкладка "Лента"
              _buildFeedList(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContactsList(dynamic contactsState) {
    final contacts = contactsState.contacts ?? [];
    
    if (contacts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.person_outline, size: 40, color: Colors.green),
            ),
            const SizedBox(height: 16),
            Text(
              'Нет контактов',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Добавьте контакты',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return TelegramContactTile(contact: contact);
      },
    );
  }

  Widget _buildChatsList(List<dynamic> combinedList) {
    final chats = combinedList
        .where((item) => item is Map && item['type'] == 'chat')
        .map((item) => item['data'] as ChatModel)
        .toList();
    
    if (chats.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.chat_bubble_outline, size: 40, color: Colors.blue),
            ),
            const SizedBox(height: 16),
            Text(
              'Нет чатов',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Начните новый разговор',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: chats.length,
      itemBuilder: (context, index) {
        final chat = chats[index];
        return TelegramChatTile(chat: chat);
      },
    );
  }

  Widget _buildFeedList() {
    if (feedPosts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.feed_outlined, size: 40, color: Colors.purple),
            ),
            const SizedBox(height: 16),
            Text(
              'Нет постов',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Создайте первый пост',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: feedPosts.length,
      itemBuilder: (context, index) {
        final post = feedPosts[index];
        return _buildFeedPostCard(post);
      },
    );
  }

  Widget _buildFeedPostCard(FeedPost post) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Заголовок поста
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _getAvatarColor(post.username),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      post.avatar,
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.username,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        post.timeAgo,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    post.category,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Заголовок и описание
            Text(
              post.title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              post.description,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            
            // Изображение (если есть)
            if (post.imageUrl != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 200,
                  width: double.infinity,
                  color: Colors.grey[300],
                  child: const Center(
                    child: Icon(Icons.image, size: 50, color: Colors.grey),
                  ),
                ),
              ),
            ],
            
            const SizedBox(height: 12),
            
            // Действия (лайки, комментарии, репосты)
            Row(
              children: [
                _buildActionButton(
                  icon: post.likedByUser ? Icons.favorite : Icons.favorite_border,
                  count: post.likes,
                  color: post.likedByUser ? Colors.red : Theme.of(context).colorScheme.onSurfaceVariant,
                  onTap: () {
                    setState(() {
                      post.likedByUser = !post.likedByUser;
                      post.likes += post.likedByUser ? 1 : -1;
                    });
                  },
                ),
                const SizedBox(width: 16),
                _buildActionButton(
                  icon: Icons.chat_bubble_outline,
                  count: post.comments,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  onTap: () {
                    // Открыть комментарии
                  },
                ),
                const SizedBox(width: 16),
                _buildActionButton(
                  icon: Icons.share_outlined,
                  count: post.shares,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  onTap: () {
                    // Поделиться
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required int count,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 4),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 14,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(List<dynamic> results) {
    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.search_off, size: 40, color: Colors.red),
            ),
            const SizedBox(height: 16),
            Text(
              'Ничего не найдено',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Попробуйте другой запрос',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final result = results[index];
        if (result is ChatModel) {
          return TelegramChatTile(chat: result);
        } else {
          return TelegramContactTile(contact: result);
        }
      },
    );
  }

  Widget _buildFAB() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7B2CBF), Color(0xFF9D4EDD)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9D4EDD).withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _showAddMenu,
          borderRadius: BorderRadius.circular(16),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Icon(Icons.edit, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  void _showAddMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Создать',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              _buildMenuOption(
                icon: Icons.edit,
                title: 'Новый пост',
                subtitle: 'Создать пост в ленте',
                color: const Color(0xFF7B2CBF),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/feed/create');
                },
              ),
              const SizedBox(height: 12),
              _buildMenuOption(
                icon: Icons.person_add,
                title: 'Новый чат',
                subtitle: 'Начать разговор с контактом',
                color: const Color(0xFF9D4EDD),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/search-contacts');
                },
              ),
              const SizedBox(height: 12),
              _buildMenuOption(
                icon: Icons.group_add,
                title: 'Новая группа',
                subtitle: 'Создать групповой чат',
                color: const Color(0xFFC77DFF),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/create-group');
                },
              ),
              const SizedBox(height: 12),
              _buildMenuOption(
                icon: Icons.public,
                title: 'Публичный чат',
                subtitle: 'Создать открытый канал',
                color: const Color(0xFFB565D8),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/create-public-chat');
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  /// 📊 Строка состояния приложения
  Widget _buildStatusLine() {
    return Consumer(
      builder: (context, ref, child) {
        final contactsState = ref.watch(contactsProvider);
        
        // Определяем текст и цвет статуса
        String statusText;
        Color statusColor;
        IconData? statusIcon;
        
        // Проверяем только состояние загрузки контактов
        if (contactsState.isLoading) {
          // Обновляем данные (контакты, аватарки)
          statusText = 'Обновление...';
          statusColor = Colors.blue;
          statusIcon = Icons.cloud_download;
        } else {
          // Всё в порядке - не показываем статус
          return const SizedBox.shrink();
        }
        
        return Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...[
              Icon(
                statusIcon,
                size: 12,
                color: statusColor,
              ),
              const SizedBox(width: 4),
            ],
              Text(
                statusText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: statusColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getTabTitle() {
    switch (_tabController.index) {
      case 0:
        return 'Чат';
      case 1:
        return 'Контакты';
      case 2:
        return 'Лента';
      default:
        return 'Чат';
    }
  }

  Color _getAvatarColor(dynamic userId) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.red,
      Colors.purple,
      Colors.orange,
      Colors.pink,
    ];
    final index = (userId?.hashCode ?? 0) % colors.length;
    return colors[index];
  }
}
