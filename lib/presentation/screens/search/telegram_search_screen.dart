import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/chat_provider.dart';
import '../../providers/contact_provider.dart';
import '../../widgets/telegram_chat_tile.dart';
import '../../widgets/telegram_contact_tile.dart';

/// Telegram-like search screen - BEAUTIFUL VERSION
class TelegramSearchScreen extends ConsumerStatefulWidget {
  const TelegramSearchScreen({super.key});

  @override
  ConsumerState<TelegramSearchScreen> createState() => _TelegramSearchScreenState();
}

class _TelegramSearchScreenState extends ConsumerState<TelegramSearchScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatsState = ref.watch(chatsProvider);
    final contactsState = ref.watch(contactsProvider);

    final chats = chatsState.chats;
    final contacts = contactsState.contacts;

    final filteredChats = _searchQuery.isEmpty
        ? <dynamic>[]
        : chats
            .where((chat) =>
                (chat.name ?? '').toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();

    final filteredContacts = _searchQuery.isEmpty
        ? <dynamic>[]
        : contacts
            .where((contact) =>
                (contact.user.displayName)
                    .toLowerCase()
                    .contains(_searchQuery.toLowerCase()) ||
                (contact.user.nickname)
                    .toLowerCase()
                    .contains(_searchQuery.toLowerCase()))
            .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: _buildSearchField(),
        automaticallyImplyLeading: false,
      ),
      body: _buildSearchResults(filteredChats, filteredContacts),
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'Поиск чатов и контактов...',
          border: InputBorder.none,
          prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
          hintStyle: TextStyle(color: Colors.grey[400]),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
        style: const TextStyle(color: Colors.black87, fontSize: 16),
        onChanged: (value) {
          setState(() => _searchQuery = value);
        },
      ),
    );
  }

  Widget _buildSearchResults(List<dynamic> chats, List<dynamic> contacts) {
    if (_searchQuery.isEmpty) {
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
              child: Icon(Icons.search, size: 40, color: Colors.blue),
            ),
            const SizedBox(height: 16),
            Text(
              'Начните поиск',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Введите имя чата или контакта',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      );
    }

    if (chats.isEmpty && contacts.isEmpty) {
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
              'Попробуйте другой поисковый запрос',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (chats.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Чаты',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey[600],
                ),
              ),
            ),
            ...chats.map((chat) => TelegramChatTile(chat: chat)),
            const SizedBox(height: 16),
          ],
          if (contacts.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'Контакты',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey[600],
                ),
              ),
            ),
            ...contacts.map((contact) => TelegramContactTile(contact: contact)),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
