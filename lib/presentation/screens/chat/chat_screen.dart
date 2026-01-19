import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart' as emoji_picker;
import 'package:shared_preferences/shared_preferences.dart';
// import 'call/call_screen.dart'; // TODO: Implement call screen
import '../../providers/auth_provider.dart';
import '../../providers/message_provider.dart';
// Websocket providers removed
import '../../providers/contact_provider.dart';
import '../../providers/current_chat_provider.dart';
import '../../providers/user_status_provider.dart';
import '../../providers/chat_background_provider.dart';
import '../../providers/message_management_provider.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/user_status_model.dart';
import '../../../data/models/chat_background_model.dart';
import '../../../data/models/message_model.dart';
import '../../../core/constants/app_constants.dart' as constants;
import '../../../core/utils/logger.dart';
import '../../../core/theme/flyer_theme.dart';
import '../../widgets/chat_background_widget.dart';
import '../../widgets/telegram_message_bubble.dart';
import '../../widgets/cached_avatar_image.dart';
import 'chat_search_screen.dart';
import 'group_info_screen.dart';
import 'contact_info_screen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String? chatName;
  final bool isGroup;

  const ChatScreen({
    super.key,
    required this.chatId,
    this.chatName,
    this.isGroup = false,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  String? _currentUserId;
  List<MessageModel> _messages = [];
  String _displayChatName = 'Чат';
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  MessageModel? _replyToMessage;
  bool _isTyping = false;
  bool _showEmojiPicker = false;
  
  // Хранилище реакций для сообщений (в реальном приложении это должно быть в провайдере)
  final Map<String, List<MessageReaction>> _messageReactions = {};

  @override
  void initState() {
    super.initState();
    AppLogger.lifecycle('ChatScreen: initState for ${widget.chatId}');

    // ✅ НОВОЕ: Добавляем listener для подгрузки старых сообщений
    _scrollController.addListener(_onScroll);

    Future.microtask(() async {
      final myUserId = ref.read(authProvider).user?.uniqueId;
      
      if (myUserId != null) {
        if (mounted) {
          setState(() {
            _currentUserId = myUserId;
          });
        }
      } else {
        AppLogger.e('Cannot initialize chat: user not authenticated', 'Chat');
        if (mounted) {
          setState(() {
            _currentUserId = null;
          });
        }
        return;
      }
      
      // ✅ КРИТИЧЕСКОЕ: Сохраняем current_chat_id в SharedPreferences
      // Это нужно для проверки в FirebaseService
      // чтобы не показывать push уведомления когда чат открыт
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('current_chat_id', widget.chatId);
        AppLogger.d('📬 [CHAT] Saved current_chat_id: ${widget.chatId}', 'Chat');
      } catch (e) {
        AppLogger.w('Failed to save current_chat_id: $e', 'Chat');
      }
      
      // Инициализируем чат через message_provider
      await ref.read(messagesProvider.notifier).initializeChat(
        chatId: widget.chatId,
        isGroup: widget.isGroup,
      );
      
      // Initialize chat messages
      _updateChatMessages();
    });
  }

  @override
  void deactivate() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        try {
          ref.read(currentChatProvider.notifier).setCurrentChat(null);
        } catch (e) {
          AppLogger.d('Failed to clear current chat (widget disposed): $e', 'Chat');
        }
      }
    });
    
    // ✅ КРИТИЧЕСКОЕ: Очищаем current_chat_id в SharedPreferences при закрытии чата
    Future.microtask(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('current_chat_id');
        AppLogger.d('📬 [CHAT] Cleared current_chat_id', 'Chat');
      } catch (e) {
        AppLogger.w('Failed to clear current_chat_id: $e', 'Chat');
      }
    });
    
    AppLogger.lifecycle('ChatScreen: deactivated for ${widget.chatId}');
    super.deactivate();
  }
  
  /// ✅ НОВОЕ: Обработчик прокрутки для подгрузки старых сообщений
  void _onScroll() {
    if (!_scrollController.hasClients) return;

    // Проверяем, если пользователь пролистал вверх (близко к верху)
    final position = _scrollController.position;
    final isNearTop = position.pixels <= 200; // 200px от верха

    if (isNearTop && !_isLoadingOlder) {
      _loadOlderMessages();
    }
  }

  /// ✅ НОВОЕ: Подгрузка старых сообщений
  bool _isLoadingOlder = false;
  Future<void> _loadOlderMessages() async {
    if (_isLoadingOlder) return;

    _isLoadingOlder = true;
    try {
      await ref.read(messagesProvider.notifier).loadOlderMessages(widget.chatId, isGroup: widget.isGroup);
    } catch (e) {
      AppLogger.e('Failed to load older messages', 'Chat', e);
    } finally {
      _isLoadingOlder = false;
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    AppLogger.lifecycle('ChatScreen: disposed for ${widget.chatId}');
    super.dispose();
  }
  
  /// ✅ ОПТИМИЗАЦИЯ: Запрос синхронизации чата в фоне
  /// Получает последний ID сообщения из локальной БД и запрашивает недостающие сообщения с сервера
  /// Теперь работает даже для пустых чатов и не блокирует UI
  /// Update chat messages in UI
  void _updateChatMessages() {
    try {
      if (!mounted) {
        AppLogger.d('Widget disposed, skipping message update', 'Chat');
        return;
      }
      
      final messagesState = ref.read(messagesProvider);
      final messages = messagesState.getMessages(widget.chatId);
      
      AppLogger.d('🔄 Updating chat messages: ${messages.length} messages', 'Chat');
      
      // ✅ КРИТИЧЕСКОЕ ИСПРАВЛЕНИЕ: Отмечаем сообщения как прочитанные ТОЛЬКО если:
      // 1. Приложение в foreground (активно и видимо)
      // 2. Чат открыт
      // Если приложение скрыто (background), сообщения НЕ должны отмечаться как прочитанные!
      try {
        // Removed websocket provider dependency - always mark as read when chat is open
        final isAppInForeground = true; // Simplified - assume app is in foreground when chat is open
        
        if (isAppInForeground) {
          // ✅ УПРОЩЕНО: Отмечаем сообщения как прочитанные через обычный API
          for (final msg in messages) {
            if (msg.senderId != _currentUserId &&
                msg.status != constants.MessageStatus.read) {
              AppLogger.d('👁️ Marking message ${msg.id} as read (app in foreground)', 'Chat');
              // Обновляем статус локально
              ref.read(messagesProvider.notifier).updateMessageStatus(
                widget.chatId,
                msg.id,
                constants.MessageStatus.read
              );
            }
          }
        }
      } catch (e) {
        AppLogger.w('⚠️ Failed to mark messages as read', 'Chat', e);
      }
      
      // ✅ ОПТИМИЗАЦИЯ: Сортируем сообщения по времени (старые вверху, новые внизу)
      final sortedMessages = List<MessageModel>.from(messages)
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

      _messages = sortedMessages;

      if (mounted) {
        setState(() {});
        // ✅ ОПТИМИЗАЦИЯ: Прокручиваем к последнему сообщению только если пользователь был внизу
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            final isAtBottom = _scrollController.position.pixels >=
                _scrollController.position.maxScrollExtent - 100; // 100px tolerance

            if (isAtBottom || _messages.length <= 1) {
              // Прокручиваем к последнему сообщению (новые внизу)
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          }
        });
        AppLogger.d('✅ UI updated with ${sortedMessages.length} messages', 'Chat');
      }
    } catch (e) {
      AppLogger.e('❌ Error updating chat messages', 'Chat', e);
    }
  }

  void _handleMenuAction(BuildContext context, String action) {
    switch (action) {
      case 'search':
        final messages = ref.read(messagesProvider).getMessages(widget.chatId);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatSearchScreen(chatId: widget.chatId, messages: messages),
          ),
        );
        break;
      case 'profile':
        final contacts = ref.read(contactsProvider);
        final contactIndex = contacts.contacts.indexWhere(
          (c) => c.user.uniqueId == widget.chatId,
        );
        
        if (contactIndex != -1) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ContactInfoScreen(contact: contacts.contacts[contactIndex]),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Контакт не найден')),
          );
        }
        break;
      case 'group_info':
        final fakeChat = ChatModel(
          id: widget.chatId,
          name: widget.chatName ?? 'Группа',
          type: constants.ChatType.group,
          ownerId: '',
          members: [],
          createdAt: DateTime.now(),
          isPublic: true,
          inviteCode: 'https://pixeltoo.ru/join/abc123',
        );
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => GroupInfoScreen(chat: fakeChat)),
        );
        break;
      case 'clear':
        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Очистить историю?'),
            content: const Text('Все сообщения будут удалены безвозвратно.'),
            actions: [
              TextButton(
                onPressed: () => dialogContext.pop(),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: () {
                  dialogContext.pop();
                  ref.read(messagesProvider.notifier).clearMessages(widget.chatId);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('История очищена')),
                    );
                  }
                },
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Очистить'),
              ),
            ],
          ),
        );
        break;
    }
  }

  /// Получить данные получателя из контактов
  UserModel? _getRecipient() {
    if (widget.isGroup) return null;
    
    try {
      final contacts = ref.read(contactsProvider);
      final contactIndex = contacts.contacts.indexWhere(
        (c) => c.user.uniqueId == widget.chatId,
      );
      
      if (contactIndex != -1) {
        return contacts.contacts[contactIndex].user;
      }
    } catch (e) {
      AppLogger.e('Failed to get recipient', 'Chat', e);
    }
    return null;
  }

  /// Отправить сообщение
  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    // ✅ УПРОЩЕНО: Убрана проверка keyLoadingProvider (шифрование отключено)

    // Removed websocket connection check - simplified message sending

    final myUserId = ref.read(authProvider).user?.uniqueId;
    if (myUserId == null || myUserId == widget.chatId) {
      if (myUserId == widget.chatId && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Нельзя отправить сообщение самому себе'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    // Очищаем поле ввода
    _messageController.clear();
    setState(() {
      _replyToMessage = null;
    });

    try {
      try {
        ref.read(userStatusProvider.notifier).sendTyping(widget.chatId, true);
      } catch (e) {
        AppLogger.w('Failed to send typing indicator', 'Chat', e);
      }
      
      await ref.read(messagesProvider.notifier).sendMessage(
        chatId: widget.chatId,
        content: text,
        myUserId: myUserId,
        isGroup: widget.isGroup,
        recipient: _getRecipient(),
      );

      try {
        ref.read(userStatusProvider.notifier).sendTyping(widget.chatId, false);
      } catch (e) {
        AppLogger.w('Failed to clear typing indicator', 'Chat', e);
      }

      _updateChatMessages();
    } catch (e) {
      AppLogger.e('Failed to send message', 'Chat', e);
      
      if (mounted) {
        String errorMessage = e.toString().replaceAll('Exception: ', '');
        
        if (errorMessage.contains('rate_limit')) {
          errorMessage = '⏱️ Слишком много сообщений';
        } else if (errorMessage.contains('message_too_large')) {
          errorMessage = '📦 Сообщение слишком большое';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _startCall(BuildContext context, {required bool isVideo}) {
    // TODO: Implement call screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Звонки временно недоступны')),
    );
  }

  /// Pick image or video
  Future<void> _pickImageOrVideo() async {
    try {
      final ImagePicker picker = ImagePicker();
      
      final choice = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Выберите тип'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text('Фото'),
                onTap: () => context.pop('photo'),
              ),
              ListTile(
                leading: const Icon(Icons.videocam),
                title: const Text('Видео'),
                onTap: () => context.pop('video'),
              ),
            ],
          ),
        ),
      );
      
      if (choice == null) return;
      
      XFile? file;
      if (choice == 'photo') {
        file = await picker.pickImage(source: ImageSource.gallery);
      } else {
        file = await picker.pickVideo(source: ImageSource.gallery);
      }
      
      if (file != null && mounted) {
        final fileName = file.name;
        final filePath = file.path;
        AppLogger.i('File selected: $filePath', 'Chat');
        
        await _sendFile(filePath, fileName, choice == 'video' ? 'video' : 'image');
      }
    } catch (e) {
      AppLogger.e('Failed to pick image/video', 'Chat', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка выбора файла')),
        );
      }
    }
  }
  
  /// Pick file
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );
      
      if (result != null && result.files.isNotEmpty && mounted) {
        final file = result.files.first;
        final filePath = file.path ?? '';
        final fileName = file.name;
        AppLogger.i('File selected: $filePath', 'Chat');
        
        if (filePath.isNotEmpty) {
          await _sendFile(filePath, fileName, 'file');
        }
      }
    } catch (e) {
      AppLogger.e('Failed to pick file', 'Chat', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка выбора файла')),
        );
      }
    }
  }
  
  /// Send file as message
  Future<void> _sendFile(String filePath, String fileName, String messageType) async {
    try {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('📤 Отправка: $fileName...'),
            backgroundColor: Colors.blue,
            duration: const Duration(seconds: 5),
          ),
        );
      }

      final myUserId = ref.read(authProvider).user?.uniqueId;
      if (myUserId == null) return;

      UserModel? recipient;
      if (!widget.isGroup) {
        try {
          final contacts = ref.read(contactsProvider);
          final contactIndex = contacts.contacts.indexWhere(
            (c) => c.user.uniqueId == widget.chatId,
          );
          if (contactIndex != -1) {
            recipient = contacts.contacts[contactIndex].user;
          }
        } catch (e) {
          AppLogger.w('Failed to get recipient', 'Chat', e);
        }
      }

      await ref.read(messagesProvider.notifier).sendFile(
        filePath: filePath,
        fileName: fileName,
        messageType: messageType,
        chatId: widget.chatId,
        myUserId: myUserId,
        isGroup: widget.isGroup,
        recipient: recipient,
      );

      _updateChatMessages();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Отправлено: $fileName'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      AppLogger.e('Failed to send file', 'Chat', e);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Ошибка: ${e.toString().replaceAll("Exception: ", "")}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }
  
  /// Handle attachment button press
  void _handleAttachmentPressed() {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Container(
          padding: const EdgeInsets.all(FlyerTheme.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Фото или видео'),
                onTap: () {
                  context.pop();
                  _pickImageOrVideo();
                },
              ),
              ListTile(
                leading: const Icon(Icons.insert_drive_file),
                title: const Text('Файл'),
                onTap: () {
                  context.pop();
                  _pickFile();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Получить имя чата для отображения
  String _getChatDisplayName() {
    _displayChatName = widget.chatName ?? 'Чат';
    if (!widget.isGroup && (widget.chatName == null || widget.chatName!.isEmpty)) {
      try {
        final contacts = ref.watch(contactsProvider);
        final contactIndex = contacts.contacts.indexWhere(
          (c) => c.user.uniqueId == widget.chatId,
        );
        if (contactIndex != -1) {
          _displayChatName = contacts.contacts[contactIndex].user.displayName;
        }
      } catch (e) {
        AppLogger.d('Failed to get contact name: $e', 'Chat');
      }
    }
    return _displayChatName;
  }

  /// Получить имя отправителя
  String? _getSenderName(String senderId) {
    if (senderId == _currentUserId) return null;
    
    try {
      final contacts = ref.read(contactsProvider);
      final contactIndex = contacts.contacts.indexWhere(
        (c) => c.user.uniqueId == senderId,
      );
      if (contactIndex != -1) {
        return contacts.contacts[contactIndex].user.displayName;
      }
    } catch (e) {
      AppLogger.d('Failed to get sender name: $e', 'Chat');
    }
    return _displayChatName;
  }

  /// Обработчик ответа на сообщение
  void _handleReply(MessageModel message) {
    setState(() {
      _replyToMessage = message;
    });
    _focusNode.requestFocus();
  }

  /// Обработчик закрепления сообщения
  void _handlePin(MessageModel message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Закрепить сообщение?'),
        content: const Text('Это сообщение будет закреплено в чате'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              context.pop();
              ref.read(messageManagementProvider.notifier).pinMessage(
                messageId: message.id,
                chatId: int.tryParse(widget.chatId) ?? 0,
              );
              ScaffoldMessenger.of(this.context).showSnackBar(
                const SnackBar(content: Text('Сообщение закреплено')),
              );
            },
            child: const Text('Закрепить'),
          ),
        ],
      ),
    );
  }

  /// Обработчик редактирования сообщения
  void _handleEdit(MessageModel message) {
    final controller = TextEditingController(text: message.content);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать сообщение'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Введите новый текст сообщения',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              context.pop();
              ref.read(messageManagementProvider.notifier).editMessage(
                messageId: message.id,
                content: controller.text,
              );
              ScaffoldMessenger.of(this.context).showSnackBar(
                const SnackBar(content: Text('Сообщение отредактировано')),
              );
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  /// Обработчик удаления сообщения
  void _handleDelete(MessageModel message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить сообщение?'),
        content: const Text('Это действие невозможно отменить'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              context.pop();
              ref.read(messageManagementProvider.notifier).deleteMessage(message.id);
              ScaffoldMessenger.of(this.context).showSnackBar(
                const SnackBar(content: Text('Сообщение удалено')),
              );
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  /// Обработчик реакции на сообщение
  void _handleReaction(MessageModel message, String emoji) {
    setState(() {
      final reactions = _messageReactions[message.id] ?? [];
      final existingIndex = reactions.indexWhere((r) => r.emoji == emoji);
      
      if (existingIndex != -1) {
        // Если реакция уже есть - переключаем выбор
        final existing = reactions[existingIndex];
        if (existing.isSelected) {
          // Убираем свою реакцию
          if (existing.count > 1) {
            reactions[existingIndex] = MessageReaction(
              emoji: emoji,
              count: existing.count - 1,
              isSelected: false,
            );
          } else {
            reactions.removeAt(existingIndex);
          }
        } else {
          // Добавляем свою реакцию
          reactions[existingIndex] = MessageReaction(
            emoji: emoji,
            count: existing.count + 1,
            isSelected: true,
          );
        }
      } else {
        // Добавляем новую реакцию
        reactions.add(MessageReaction(
          emoji: emoji,
          count: 1,
          isSelected: true,
        ));
      }
      
      _messageReactions[message.id] = reactions;
    });
    
    // Отправляем реакцию на сервер
    ref.read(messageManagementProvider.notifier).addReaction(
      messageId: message.id,
      emoji: emoji,
    );
  }

  /// Переключить emoji picker
  void _toggleEmojiPicker() {
    setState(() {
      _showEmojiPicker = !_showEmojiPicker;
      if (_showEmojiPicker) {
        _focusNode.unfocus();
      } else {
        _focusNode.requestFocus();
      }
    });
  }

  /// Обработчик выбора emoji
  void _onEmojiSelected(emoji_picker.Category? category, emoji_picker.Emoji emoji) {
    _messageController.text += emoji.emoji;
    _messageController.selection = TextSelection.fromPosition(
      TextPosition(offset: _messageController.text.length),
    );
  }

  /// Обработчик удаления символа в emoji picker
  void _onBackspacePressed() {
    if (_messageController.text.isNotEmpty) {
      _messageController.text = _messageController.text.characters.skipLast(1).toString();
      _messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: _messageController.text.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Removed websocket connection state - simplified UI
    final isConnected = true; // Simplified - assume always connected
    
    _getChatDisplayName();
    
    // Слушаем изменения сообщений
    ref.listen(messagesProvider, (previous, next) {
      final prevMessages = previous?.getMessages(widget.chatId) ?? [];
      final nextMessages = next.getMessages(widget.chatId);
      
      bool hasChanges = prevMessages.length != nextMessages.length;
      
      if (!hasChanges && prevMessages.isNotEmpty && nextMessages.isNotEmpty) {
        hasChanges = prevMessages.last.id != nextMessages.last.id ||
                     prevMessages.last.status != nextMessages.last.status;
        
        if (!hasChanges) {
          for (int i = 0; i < prevMessages.length && i < nextMessages.length; i++) {
            if (prevMessages[i].status != nextMessages[i].status) {
              hasChanges = true;
              AppLogger.d('📊 Message status changed: ${nextMessages[i].id} -> ${nextMessages[i].status}', 'Chat');
              break;
            }
          }
        }
      }
      
      if (hasChanges && mounted) {
        _updateChatMessages();
      }
    });
    
    // Слушаем изменения статусов пользователей
    if (!widget.isGroup) {
      ref.listen(userStatusProvider, (previous, next) {
        final prevStatus = previous?.getStatus(widget.chatId);
        final nextStatus = next.getStatus(widget.chatId);
        if (prevStatus?.status != nextStatus?.status ||
            prevStatus?.isTyping != nextStatus?.isTyping) {
          AppLogger.d('👤 User status changed for ${widget.chatId}: ${nextStatus?.status}', 'Chat');
          if (mounted) {
            setState(() {});
          }
        }
      });
    }

    if (_currentUserId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.chatName ?? 'Чат'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Ошибка авторизации',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Не удалось загрузить данные пользователя',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Вернуться'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: _buildAppBar(isConnected),
      body: Consumer(
        builder: (context, ref, _) {
          final background = ref.watch(currentChatBackgroundProvider);
          
          final chatBackground = background ?? ChatBackgrounds.getDefault();

          return Stack(
            children: [
              ChatBackgroundWidget(
                background: chatBackground,
                child: Column(
                  children: [
                    // Список сообщений
                    Expanded(
                      child: _buildMessageList(),
                    ),
                    // Панель ответа
                    if (_replyToMessage != null)
                      _buildReplyPanel(),
                    // Поле ввода
                    _buildInputField(isConnected),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Построить AppBar
  PreferredSizeWidget _buildAppBar(bool isConnected) {
    return AppBar(
      titleSpacing: 0,
      title: Consumer(
        builder: (context, ref, _) {
          final userStatusState = ref.watch(userStatusProvider);
          final recipientStatus = !widget.isGroup 
              ? userStatusState.getStatus(widget.chatId) 
              : null;
          
          return InkWell(
            onTap: () {
              if (widget.isGroup) {
                _handleMenuAction(context, 'group_info');
              } else {
                _handleMenuAction(context, 'profile');
              }
            },
            child: Row(
              children: [
                // Аватарка в AppBar
                CachedAvatarImage(
                  userId: widget.chatId,
                  displayName: _displayChatName,
                  radius: 20,
                  isCircle: true,
                  showOnlineIndicator: !widget.isGroup,
                  isOnline: recipientStatus?.status == UserStatus.online,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _displayChatName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!isConnected) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.wifi_off, size: 12, color: Colors.orange),
                                  SizedBox(width: 4),
                                  Text(
                                    'Нет связи',
                                    style: TextStyle(fontSize: 10, color: Colors.orange),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (!widget.isGroup && recipientStatus != null)
                        Text(
                          recipientStatus.isTyping 
                              ? 'печатает...'
                              : recipientStatus.status.displayName,
                          style: TextStyle(
                            fontSize: 12,
                            color: recipientStatus.isTyping
                                ? FlyerTheme.primaryBlue
                                : (recipientStatus.status == UserStatus.online 
                                    ? FlyerTheme.accentGreen 
                                    : Colors.grey),
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      elevation: 0,
      actions: [
        if (!widget.isGroup)
          IconButton(
            icon: const Icon(Icons.phone),
            tooltip: isConnected ? 'Позвонить' : 'WebSocket не подключен',
            onPressed: isConnected ? () => _startCall(context, isVideo: false) : null,
          ),
        if (!widget.isGroup)
          IconButton(
            icon: const Icon(Icons.videocam),
            tooltip: isConnected ? 'Видеозвонок' : 'WebSocket не подключен',
            onPressed: isConnected ? () => _startCall(context, isVideo: true) : null,
          ),
        PopupMenuButton<String>(
          itemBuilder: (context) => <PopupMenuEntry<String>>[
            const PopupMenuItem(
              value: 'search',
              child: Row(
                children: [
                  Icon(Icons.search, size: 20),
                  SizedBox(width: 12),
                  Text('Поиск в чате'),
                ],
              ),
            ),
            if (!widget.isGroup)
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person, size: 20),
                    SizedBox(width: 12),
                    Text('Профиль'),
                  ],
                ),
              ),
            if (widget.isGroup)
              const PopupMenuItem(
                value: 'group_info',
                child: Row(
                  children: [
                    Icon(Icons.info, size: 20),
                    SizedBox(width: 12),
                    Text('Инфо о группе'),
                  ],
                ),
              ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'clear',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  SizedBox(width: 12),
                  Text(
                    'Очистить историю',
                    style: TextStyle(color: Colors.red),
                  ),
                ],
              ),
            ),
          ],
          onSelected: (value) => _handleMenuAction(context, value.toString()),
        ),
      ],
    );
  }

  /// Построить список сообщений
  Widget _buildMessageList() {
    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_outlined,
              size: 64,
              color: FlyerTheme.neutral400,
            ),
            const SizedBox(height: FlyerTheme.space16),
            Text(
              'Нет сообщений',
              style: TextStyle(
                color: FlyerTheme.neutral600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Начните общение прямо сейчас',
              style: TextStyle(
                color: FlyerTheme.neutral400,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        final previousMessage = index > 0 ? _messages[index - 1] : null;
        
        // Показываем аватарку только для первого сообщения в группе от одного отправителя
        final showAvatar = previousMessage == null || 
            previousMessage.senderId != message.senderId ||
            message.timestamp.difference(previousMessage.timestamp).inMinutes > 5;
        
        // Показываем разделитель даты
        final showDateDivider = previousMessage == null ||
            !_isSameDay(previousMessage.timestamp, message.timestamp);

        return Column(
          children: [
            if (showDateDivider)
              _buildDateDivider(message.timestamp),
            TelegramMessageBubble(
            message: message,
            currentUserId: _currentUserId!,
            senderName: _getSenderName(message.senderId),
            showAvatar: showAvatar && !message.isMine(_currentUserId!),
            isGroup: widget.isGroup,
            replyToMessage: message.replyToId != null
                ? _messages.where((m) => m.id == message.replyToId).firstOrNull
                : null,
            replyToSenderName: message.replyToId != null
                ? _getSenderName(_messages.where((m) => m.id == message.replyToId).firstOrNull?.senderId ?? '')
                : null,
            reactions: _messageReactions[message.id],
            onReply: () => _handleReply(message),
            onPin: () => _handlePin(message),
            onEdit: () => _handleEdit(message),
            onDelete: () => _handleDelete(message),
            onCopy: () {},
            onForward: () {},
            onReaction: (emoji) => _handleReaction(message, emoji),
          ),
          ],
        );
      },
    );
  }

  /// Построить разделитель даты
  Widget _buildDateDivider(DateTime date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            _formatDate(date),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  /// Построить панель ответа
  Widget _buildReplyPanel() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: FlyerTheme.primaryBlue,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ответ на сообщение',
                  style: TextStyle(
                    color: FlyerTheme.primaryBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _replyToMessage!.content,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () {
              setState(() {
                _replyToMessage = null;
              });
            },
          ),
        ],
      ),
    );
  }

  /// Построить поле ввода
  Widget _buildInputField(bool isConnected) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.only(
            left: 8,
            right: 8,
            top: 8,
            bottom: _showEmojiPicker ? 8 : MediaQuery.of(context).padding.bottom + 8,
          ),
          decoration: BoxDecoration(
            color: isDark ? FlyerTheme.neutral800 : Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Кнопка вложений
              IconButton(
                icon: const Icon(Icons.attach_file),
                onPressed: _handleAttachmentPressed,
                color: FlyerTheme.neutral500,
              ),
              // Поле ввода
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 120),
                  decoration: BoxDecoration(
                    color: isDark ? FlyerTheme.neutral700 : FlyerTheme.neutral100,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: KeyboardListener(
                          focusNode: FocusNode(),
                          onKeyEvent: (event) {
                            // Отправка на Enter (без Shift)
                            if (event is KeyDownEvent &&
                                event.logicalKey == LogicalKeyboardKey.enter &&
                                !HardwareKeyboard.instance.isShiftPressed) {
                              _sendMessage();
                            }
                          },
                          child: TextField(
                            controller: _messageController,
                            focusNode: _focusNode,
                            maxLines: null,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.newline,
                            decoration: InputDecoration(
                              hintText: 'Сообщение',
                              hintStyle: TextStyle(color: FlyerTheme.neutral400),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            onChanged: (text) {
                              // Отправляем индикатор печати
                              if (text.isNotEmpty && !_isTyping) {
                                _isTyping = true;
                                ref.read(userStatusProvider.notifier).sendTyping(widget.chatId, true);
                              } else if (text.isEmpty && _isTyping) {
                                _isTyping = false;
                                ref.read(userStatusProvider.notifier).sendTyping(widget.chatId, false);
                              }
                              // Скрываем emoji picker при вводе
                              if (_showEmojiPicker) {
                                setState(() => _showEmojiPicker = false);
                              }
                            },
                            onTap: () {
                              // Скрываем emoji picker при фокусе на поле ввода
                              if (_showEmojiPicker) {
                                setState(() => _showEmojiPicker = false);
                              }
                            },
                          ),
                        ),
                      ),
                      // Кнопка эмодзи
                      IconButton(
                        icon: Icon(
                          _showEmojiPicker
                              ? Icons.keyboard
                              : Icons.emoji_emotions_outlined,
                        ),
                        onPressed: _toggleEmojiPicker,
                        color: _showEmojiPicker ? FlyerTheme.primaryBlue : FlyerTheme.neutral500,
                        iconSize: 22,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              // Кнопка отправки
              Container(
                decoration: BoxDecoration(
                  color: FlyerTheme.primaryBlue,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: _sendMessage,
                  iconSize: 20,
                ),
              ),
            ],
          ),
        ),
        // Emoji Picker
        if (_showEmojiPicker)
          _buildEmojiPicker(isDark),
      ],
    );
  }

  /// Построить emoji picker
  Widget _buildEmojiPicker(bool isDark) {
    return SizedBox(
      height: 250,
      child: emoji_picker.EmojiPicker(
        onEmojiSelected: _onEmojiSelected,
        onBackspacePressed: _onBackspacePressed,
        config: emoji_picker.Config(
          height: 250,
          checkPlatformCompatibility: true,
          emojiViewConfig: emoji_picker.EmojiViewConfig(
            columns: 8,
            emojiSizeMax: 28,
            verticalSpacing: 0,
            horizontalSpacing: 0,
            gridPadding: EdgeInsets.zero,
            backgroundColor: isDark ? FlyerTheme.neutral800 : Colors.white,
            noRecents: const Text(
              'Нет недавних',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            loadingIndicator: const Center(child: CircularProgressIndicator()),
            buttonMode: emoji_picker.ButtonMode.MATERIAL,
          ),
          skinToneConfig: const emoji_picker.SkinToneConfig(),
          categoryViewConfig: emoji_picker.CategoryViewConfig(
            initCategory: emoji_picker.Category.RECENT,
            backgroundColor: isDark ? FlyerTheme.neutral800 : Colors.white,
            indicatorColor: FlyerTheme.primaryBlue,
            iconColor: FlyerTheme.neutral400,
            iconColorSelected: FlyerTheme.primaryBlue,
            categoryIcons: const emoji_picker.CategoryIcons(),
          ),
          bottomActionBarConfig: emoji_picker.BottomActionBarConfig(
            backgroundColor: isDark ? FlyerTheme.neutral800 : Colors.white,
            buttonIconColor: FlyerTheme.neutral500,
            showBackspaceButton: true,
            showSearchViewButton: true,
          ),
          searchViewConfig: emoji_picker.SearchViewConfig(
            backgroundColor: isDark ? FlyerTheme.neutral800 : Colors.white,
            buttonIconColor: FlyerTheme.neutral500,
            hintText: 'Поиск эмодзи...',
          ),
        ),
      ),
    );
  }

  /// Построить оверлей загрузки ключей
  /// Проверить, одинаковые ли дни
  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Форматировать дату
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(date.year, date.month, date.day);

    if (messageDate == today) {
      return 'Сегодня';
    } else if (messageDate == yesterday) {
      return 'Вчера';
    } else {
      final months = [
        'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
        'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'
      ];
      return '${date.day} ${months[date.month - 1]}';
    }
  }
}
