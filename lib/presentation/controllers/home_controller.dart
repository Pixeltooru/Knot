import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';
import '../providers/chat_provider.dart';
import '../providers/contact_provider.dart';

/// Controller for home screen business logic
class HomeController {
  final WidgetRef ref;
  final BuildContext? context;  // ✅ Сделали опциональным

  HomeController(this.ref, this.context);

  /// Load initial data (chats and contacts)
  Future<void> loadInitialData() async {
    AppLogger.ui('HomeController: Loading initial data');
    
    try {
      await Future.wait([
        ref.read(chatsProvider.notifier).loadChats(),
        ref.read(contactsProvider.notifier).loadContacts(),
      ]).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          AppLogger.e('HomeController: Data loading timeout', 'Home');
          throw Exception('Превышено время ожидания');
        },
      );
      AppLogger.d('HomeController: Data loaded successfully', 'Home');
    } catch (e, stackTrace) {
      AppLogger.e('HomeController: Failed to load data', 'Home', e, stackTrace);
      rethrow;
    }
  }

  /// Refresh all data
  Future<void> refreshData() async {
    AppLogger.ui('HomeController: Refreshing data');
    await loadInitialData();
  }

  /// Get combined list of chats and contacts
  List<dynamic> getCombinedList() {
    final chatsState = ref.watch(chatsProvider);
    final contactsState = ref.watch(contactsProvider);

    final List<dynamic> combined = [];
    
    // Add chats
    combined.addAll(chatsState.chats.map((chat) => {
      'type': 'chat',
      'data': chat,
      'timestamp': chat.lastMessage?.timestamp ?? chat.createdAt,
    }));

    // Add contacts
    combined.addAll(contactsState.contacts.map((contact) => {
      'type': 'contact',
      'data': contact,
      'timestamp': DateTime.now(), // Contacts don't have timestamps
    }));

    // Sort by timestamp (most recent first)
    combined.sort((a, b) {
      final aTime = a['timestamp'] as DateTime;
      final bTime = b['timestamp'] as DateTime;
      return bTime.compareTo(aTime);
    });

    return combined;
  }

  /// Search in chats and contacts
  List<dynamic> search(String query) {
    if (query.isEmpty) return getCombinedList();

    final chatsState = ref.read(chatsProvider);
    final contactsState = ref.read(contactsProvider);
    final lowerQuery = query.toLowerCase();

    final List<dynamic> results = [];

    // Search in chats
    for (final chat in chatsState.chats) {
      if (chat.name?.toLowerCase().contains(lowerQuery) ?? false) {
        results.add({
          'type': 'chat',
          'data': chat,
          'timestamp': chat.lastMessage?.timestamp ?? chat.createdAt,
        });
      }
    }

    // Search in contacts
    for (final contact in contactsState.contacts) {
      final username = contact.user.nickname.toLowerCase();
      final displayName = contact.user.displayName.toLowerCase();
      if (username.contains(lowerQuery) || displayName.contains(lowerQuery)) {
        results.add({
          'type': 'contact',
          'data': contact,
          'timestamp': DateTime.now(),
        });
      }
    }

    return results;
  }
}
