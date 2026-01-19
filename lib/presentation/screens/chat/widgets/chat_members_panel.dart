import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../widgets/cached_avatar_image.dart';

class ChatMembersPanel extends ConsumerWidget {
  final String chatName;
  final List<String> memberNames;
  final VoidCallback onClose;

  const ChatMembersPanel({
    required this.chatName,
    required this.memberNames,
    required this.onClose,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: 280,
      color: Colors.white,
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  chatName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onClose,
                  tooltip: 'Закрыть',
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          
          // Members List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: memberNames.length,
              itemBuilder: (context, index) {
                final name = memberNames[index];
                // Примечание: здесь нет userId, поэтому используем имя как fallback
                return ListTile(
                  leading: CachedAvatarImage(
                    userId: name, // Используем имя как временный ID
                    displayName: name,
                    radius: 20,
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.more_vert_rounded, size: 20),
                  onTap: () {
                    // Открыть профиль участника
                    context.push('/profile/$name');
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
