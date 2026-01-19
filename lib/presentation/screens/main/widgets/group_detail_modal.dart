import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/logger.dart';
import '../../../../data/models/chat_model.dart';
import '../../../../data/models/message_model.dart';
import '../../../widgets/cached_avatar_image.dart';

class GroupDetailModal extends ConsumerStatefulWidget {
  final ChatModel group;

  const GroupDetailModal({
    required this.group,
    super.key,
  });

  @override
  ConsumerState<GroupDetailModal> createState() => _GroupDetailModalState();
}

class _GroupDetailModalState extends ConsumerState<GroupDetailModal> {
  late ScrollController _scrollController;
  final TextEditingController _messageController = TextEditingController();
  bool _isLoadingMessages = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _loadMessages();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    if (_isLoadingMessages) return;
    
    setState(() => _isLoadingMessages = true);
    try {
      // Загружаем сообщения для группы
      AppLogger.d('Loading messages for group: ${widget.group.id}', 'GroupModal');
    } catch (e) {
      AppLogger.e('Failed to load messages', 'GroupModal', e);
    } finally {
      setState(() => _isLoadingMessages = false);
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    
    try {
      // Отправляем сообщение в группу
      AppLogger.d('Sending message to group: ${widget.group.id}', 'GroupModal');
    } catch (e) {
      AppLogger.e('Failed to send message', 'GroupModal', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
          maxWidth: 500,
        ),
        child: Column(
          children: [
            // Header
            _buildHeader(context),
            
            // Messages List
            Expanded(
              child: _buildMessagesList(),
            ),
            
            // Input Field
            _buildInputField(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.deepPurple.shade400,
            Colors.deepPurple.shade600,
          ],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Avatar Stack
              Expanded(
                child: _buildAvatarStack(),
              ),
              // Close Button
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
                tooltip: 'Закрыть',
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Group Name
          Text(
            widget.group.name ?? 'Группа',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          
          // Group Description (lastMessage as description)
          if (widget.group.lastMessage?.content != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                widget.group.lastMessage!.content,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          
          const SizedBox(height: 12),
          
          // Action Button
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _sendMessage,
              icon: const Icon(Icons.message_rounded, size: 18),
              label: const Text('Написать в чат'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.deepPurple.shade600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarStack() {
    // Отображаем стэк аватаров участников группы (макет)
    final maxAvatars = 3;
    final avatarSize = 40.0;
    final overlapSize = 12.0;

    return SizedBox(
      height: avatarSize + 8,
      child: Stack(
        children: List.generate(
          maxAvatars,
          (index) => Positioned(
            left: index * (avatarSize - overlapSize),
            child: Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                color: Colors.deepPurple.shade200,
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessagesList() {
    if (_isLoadingMessages) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    // Пример сообщений (в реальном приложении загружаются с сервера)
    final messages = <MessageModel>[];

    if (messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 48,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 12),
            Text(
              'Нет сообщений',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(12),
      itemCount: messages.length,
      itemBuilder: (context, index) => _buildMessageTile(messages[index]),
    );
  }

  Widget _buildMessageTile(MessageModel message) {
    final senderName = message.senderId;
    final timestamp = message.timestamp;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          CachedAvatarImage(
            userId: message.senderId,
            displayName: senderName,
            radius: 20,
          ),
          const SizedBox(width: 12),
          
          // Message Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      senderName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      _formatTime(timestamp),
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  message.content,
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: 'Написать сообщение...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                suffixIcon: _messageController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _messageController.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
              maxLines: 1,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 8),
          FloatingActionButton(
            mini: true,
            onPressed: _messageController.text.isEmpty ? null : _sendMessage,
            child: const Icon(Icons.send_rounded, size: 18),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Сейчас';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}м назад';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}ч назад';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}д назад';
    } else {
      return DateFormat('dd.MM.yyyy').format(dateTime);
    }
  }
}
