import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/logger.dart';
import '../providers/contact_provider.dart';
import '../providers/chat_provider.dart';

/// Controller for chat/contact info screen business logic
class ChatInfoController {
  final WidgetRef ref;
  final BuildContext context;

  ChatInfoController(this.ref, this.context);

  /// Delete chat history
  Future<bool> deleteChatHistory(String chatId) async {
    AppLogger.ui('ChatInfoController: Deleting chat history for: $chatId');
    
    try {
      final success = await ref.read(chatsProvider.notifier).deleteChatHistory(chatId);
      if (success) {
        AppLogger.d('Chat history deleted', 'ChatInfo');
      } else {
        AppLogger.w('Failed to delete chat history', 'ChatInfo');
      }
      return success;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to delete chat history', 'ChatInfo', e, stackTrace);
      return false;
    }
  }

  /// Delete chat
  Future<bool> deleteChat(String chatId) async {
    AppLogger.ui('ChatInfoController: Deleting chat: $chatId');
    
    try {
      final success = await ref.read(chatsProvider.notifier).deleteChat(chatId);
      if (success) {
        AppLogger.d('Chat deleted', 'ChatInfo');
      } else {
        AppLogger.w('Failed to delete chat', 'ChatInfo');
      }
      return success;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to delete chat', 'ChatInfo', e, stackTrace);
      return false;
    }
  }

  /// Delete contact
  Future<bool> deleteContact(String uniqueId) async {
    AppLogger.ui('ChatInfoController: Deleting contact: $uniqueId');
    
    try {
      final success = await ref.read(contactsProvider.notifier).removeContact(uniqueId);
      if (success) {
        AppLogger.d('Contact deleted', 'ChatInfo');
      } else {
        AppLogger.w('Failed to delete contact', 'ChatInfo');
      }
      return success;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to delete contact', 'ChatInfo', e, stackTrace);
      return false;
    }
  }

  /// Toggle notification sound
  Future<bool> toggleNotificationSound(String chatId, bool enabled) async {
    AppLogger.ui('ChatInfoController: Toggle notification sound for $chatId: $enabled');
    
    try {
      // Note: This is a simplified implementation. In production, you'd want to store
      // Сохранение настроек уведомлений в локальное хранилище
      // В будущем можно добавить синхронизацию с сервером
      AppLogger.d('Notification sound toggled for $chatId: $enabled', 'ChatInfo');
      
      // Сохранение настроек локально через SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('notification_sound_$chatId', enabled);
      
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to toggle notification sound', 'ChatInfo', e, stackTrace);
      return false;
    }
  }

  /// Block/unblock user
  Future<bool> toggleBlockUser(String uniqueId, bool block) async {
    AppLogger.ui('ChatInfoController: ${block ? "Block" : "Unblock"} user: $uniqueId');
    
    try {
      // Блокировка/разблокировка пользователя через API
      AppLogger.d('User ${block ? "blocked" : "unblocked"}: $uniqueId', 'ChatInfo');
      
      // Сохранение статуса блокировки локально
      final prefs = await SharedPreferences.getInstance();
      final blockedUsers = prefs.getStringList('blocked_users') ?? [];
      
      if (block) {
        if (!blockedUsers.contains(uniqueId)) {
          blockedUsers.add(uniqueId);
        }
      } else {
        blockedUsers.remove(uniqueId);
      }
      
      await prefs.setStringList('blocked_users', blockedUsers);
      
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to ${block ? "block" : "unblock"} user', 'ChatInfo', e, stackTrace);
      return false;
    }
  }
}