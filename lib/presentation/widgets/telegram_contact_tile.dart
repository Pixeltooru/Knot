import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'cached_avatar_image.dart';

/// Telegram-like contact tile widget
class TelegramContactTile extends ConsumerWidget {
  final dynamic contact;

  const TelegramContactTile({
    super.key,
    required this.contact,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Безопасное извлечение полей
    final contactId = (contact is Map)
        ? contact['uniqueId']
        : (contact.user?.uniqueId ?? contact.id);
    final displayName = (contact is Map)
        ? (contact['displayName'] ?? 'Неизвестный контакт')
        : (contact.user?.displayName ?? contact.id ?? 'Неизвестный контакт');
    
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () {
          if (contactId != null && contactId.toString().isNotEmpty) {
            context.push('/chat/$contactId');
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              // Avatar
              _buildAvatar(),
              const SizedBox(width: 12),
              // Contact info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (contact is Map)
                          ? (contact['phone'] ?? '@${contact['username'] ?? 'unknown'}')
                          : (contact.user?.phone ?? '@${contact.user?.username ?? 'unknown'}'),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[500],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Action button
              IconButton(
                icon: const Icon(Icons.message, color: Colors.blue, size: 20),
                onPressed: () {
                  final chatId = (contact is Map) 
                      ? contact['uniqueId'] 
                      : (contact.user?.uniqueId ?? contact.id);
                  if (chatId != null && chatId.toString().isNotEmpty) {
                    context.push('/chat/$chatId');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    final contactId = (contact is Map)
        ? (contact['uniqueId'] as String?)
        : (contact.user?.uniqueId as String?);
    final displayName = (contact is Map)
        ? (contact['displayName'] ?? 'U')
        : (contact.user?.displayName ?? contact.id ?? 'U');
    
    // Если есть userId, используем CachedAvatarImage
    if (contactId != null && contactId.isNotEmpty) {
      return CachedAvatarImage(
        userId: contactId,
        displayName: displayName,
        radius: 24,
      );
    }
    
    // Fallback для контактов без userId
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: _getAvatarColor(),
        borderRadius: BorderRadius.circular(24),
      ),
      child: _buildAvatarPlaceholder(),
    );
  }

  Widget _buildAvatarPlaceholder() {
    final name = (contact is Map)
        ? (contact['displayName'] ?? 'U')
        : (contact.user?.displayName ?? contact.id ?? 'U');
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    
    return Center(
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Color _getAvatarColor() {
    final colors = [
      Colors.blue[400],
      Colors.green[400],
      Colors.red[400],
      Colors.purple[400],
      Colors.orange[400],
      Colors.pink[400],
      Colors.teal[400],
      Colors.indigo[400],
    ];
    final contactId = (contact is Map)
        ? contact['uniqueId']
        : (contact.user?.uniqueId ?? contact.id);
    final index = (contactId?.hashCode ?? 0) % colors.length;
    return colors[index] ?? Colors.blue;
  }
}
