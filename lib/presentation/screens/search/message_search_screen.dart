import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/telegram_chat_tile.dart';
import '../../../core/utils/logger.dart';
import '../../widgets/cached_avatar_image.dart';

/// ✨ Экран поиска сообщений - красивый Telegram-like дизайн
class MessageSearchScreen extends ConsumerStatefulWidget {
  const MessageSearchScreen({super.key});

  @override
  ConsumerState<MessageSearchScreen> createState() => _MessageSearchScreenState();
}

class _MessageSearchScreenState extends ConsumerState<MessageSearchScreen> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  String _searchQuery = '';

  // Демо данные для недавних поисков
  final List<String> _recentSearches = [
    'Привет',
    'Встреча',
    'Проект',
    'Документ',
    'Фото',
  ];

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatsState = ref.watch(chatsProvider);
    final chats = chatsState.chats;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surface,
        automaticallyImplyLeading: false,
        title: _buildSearchField(context),
        centerTitle: false,
      ),
      body: _searchQuery.isEmpty
          ? _buildRecentSearches(context)
          : _buildSearchResults(context, chats),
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
        focusNode: _focusNode,
        autofocus: true,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Поиск сообщений...',
          border: InputBorder.none,
          prefixIcon: Icon(
            Icons.search,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            size: 20,
          ),
          hintStyle: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 16,
        ),
        onChanged: (value) {
          setState(() => _searchQuery = value);
        },
      ),
    );
  }

  Widget _buildRecentSearches(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Недавние поиски
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Недавние поиски',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 56,
            child: Stack(
              children: [
                ...List.generate(
                  _recentSearches.length + 1,
                  (index) => Positioned(
                    left: index * 48,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          width: 4,
                          color: Theme.of(context).colorScheme.surface,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: index < _recentSearches.length
                          ? CachedAvatarImage(
                              userId: _recentSearches[index],
                              displayName: _recentSearches[index],
                              radius: 26,
                            )
                          : _buildRoundedCounter(context, _recentSearches.length),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Рекомендуемые контакты
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Рекомендуемые',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ..._buildSuggestedContacts(context),
        ],
      ),
    );
  }

  List<Widget> _buildSuggestedContacts(BuildContext context) {
    final suggestedNames = [
      'Иван Петров',
      'Мария Сидорова',
      'Алексей Иванов',
      'Елена Смирнова',
    ];

    return suggestedNames.map((name) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: CachedAvatarImage(
          userId: name, // Демо данные - используем имя как ID
          displayName: name,
          radius: 20,
        ),
        title: Text(
          name,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        onTap: () {
          AppLogger.i('Selected: $name', 'MessageSearch');
        },
      );
    }).toList();
  }

  Widget _buildRoundedCounter(BuildContext context, int total) {
    return Container(
      height: 52,
      width: 52,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surfaceContainerHighest
            : Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          '$total+',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults(BuildContext context, List<dynamic> chats) {
    final filteredChats = chats
        .where((chat) =>
            (chat.name ?? '')
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()) ||
            (chat.lastMessage ?? '')
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()))
        .toList();

    if (filteredChats.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF9D4EDD).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.search_off,
                size: 40,
                color: Color(0xFF9D4EDD),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Ничего не найдено',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Попробуйте другой запрос',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: filteredChats.length,
      itemBuilder: (context, index) {
        final chat = filteredChats[index];
        return TelegramChatTile(chat: chat);
      },
    );
  }
}
