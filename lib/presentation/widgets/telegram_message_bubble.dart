import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/flyer_theme.dart';
import '../../core/constants/app_constants.dart' as constants;
import '../../data/models/message_model.dart';
import 'cached_avatar_image.dart';

/// Модель реакции на сообщение
class MessageReaction {
  final String emoji;
  final int count;
  final bool isSelected;

  const MessageReaction({
    required this.emoji,
    this.count = 1,
    this.isSelected = false,
  });
}

/// 💬 Telegram-style сообщение с временем внутри пузыря
///
/// Особенности:
/// - Время отправки внутри сообщения (справа внизу)
/// - Аватарка получателя с кешированием
/// - Контекстное меню (зажатие на мобильных, правый клик на ПК)
/// - Статус сообщения (галочки)
/// - Поддержка реакций
/// - Отображение ответа на сообщение
class TelegramMessageBubble extends ConsumerStatefulWidget {
  final MessageModel message;
  final String currentUserId;
  final String? senderName;
  final String? senderAvatarUrl;
  final bool showAvatar;
  final bool isGroup;
  final VoidCallback? onReply;
  final VoidCallback? onPin;
  final Function(String emoji)? onReaction;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onCopy;
  final VoidCallback? onForward;
  final MessageModel? replyToMessage;
  final String? replyToSenderName;
  final List<MessageReaction>? reactions;

  const TelegramMessageBubble({
    super.key,
    required this.message,
    required this.currentUserId,
    this.senderName,
    this.senderAvatarUrl,
    this.showAvatar = true,
    this.isGroup = false,
    this.onReply,
    this.onPin,
    this.onReaction,
    this.onEdit,
    this.onDelete,
    this.onCopy,
    this.onForward,
    this.replyToMessage,
    this.replyToSenderName,
    this.reactions,
  });

  @override
  ConsumerState<TelegramMessageBubble> createState() => _TelegramMessageBubbleState();
}

class _TelegramMessageBubbleState extends ConsumerState<TelegramMessageBubble> {
  bool _isHovered = false;
  OverlayEntry? _menuOverlay;

  bool get isSent => widget.message.senderId == widget.currentUserId;
  
  @override
  void dispose() {
    _removeMenuOverlay();
    super.dispose();
  }

  void _removeMenuOverlay() {
    _menuOverlay?.remove();
    _menuOverlay = null;
  }

  /// Показать контекстное меню
  void _showContextMenu(BuildContext context, Offset globalPosition) {
    _removeMenuOverlay();
    
    final overlay = Overlay.of(context);
    final screenSize = MediaQuery.of(context).size;
    
    // Вычисляем позицию меню
    double left = globalPosition.dx;
    double top = globalPosition.dy;
    
    // Корректируем позицию если меню выходит за экран
    const menuWidth = 200.0;
    const menuHeight = 280.0;
    
    if (left + menuWidth > screenSize.width) {
      left = screenSize.width - menuWidth - 16;
    }
    if (top + menuHeight > screenSize.height) {
      top = screenSize.height - menuHeight - 16;
    }
    
    _menuOverlay = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // Затемнение фона
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeMenuOverlay,
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
              ),
            ),
          ),
          // Меню
          Positioned(
            left: left,
            top: top,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              child: _buildContextMenu(context),
            ),
          ),
        ],
      ),
    );
    
    overlay.insert(_menuOverlay!);
  }

  /// Построить контекстное меню
  Widget _buildContextMenu(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: isDark ? FlyerTheme.neutral800 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Ответить
          _buildMenuItem(
            icon: Icons.reply,
            label: 'Ответить',
            onTap: () {
              _removeMenuOverlay();
              widget.onReply?.call();
            },
          ),
          // Реакция
          _buildMenuItem(
            icon: Icons.emoji_emotions_outlined,
            label: 'Реакция',
            onTap: () {
              _removeMenuOverlay();
              _showReactionPicker(context, isQuick: false);
            },
          ),
          // Закрепить
          _buildMenuItem(
            icon: Icons.push_pin_outlined,
            label: 'Закрепить',
            onTap: () {
              _removeMenuOverlay();
              widget.onPin?.call();
            },
          ),
          // Копировать
          _buildMenuItem(
            icon: Icons.copy,
            label: 'Копировать',
            onTap: () {
              _removeMenuOverlay();
              Clipboard.setData(ClipboardData(text: widget.message.content));
              widget.onCopy?.call();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Скопировано'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
          // Переслать
          _buildMenuItem(
            icon: Icons.forward,
            label: 'Переслать',
            onTap: () {
              _removeMenuOverlay();
              widget.onForward?.call();
            },
          ),
          // Редактировать (только для своих сообщений)
          if (isSent)
            _buildMenuItem(
              icon: Icons.edit,
              label: 'Редактировать',
              onTap: () {
                _removeMenuOverlay();
                widget.onEdit?.call();
              },
            ),
          // Удалить (только для своих сообщений)
          if (isSent)
            _buildMenuItem(
              icon: Icons.delete_outline,
              label: 'Удалить',
              color: Colors.red,
              onTap: () {
                _removeMenuOverlay();
                widget.onDelete?.call();
              },
            ),
        ],
      ),
    );
  }

  /// Построить элемент меню
  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = color ?? (isDark ? Colors.white : FlyerTheme.neutral900);
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: textColor),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Показать выбор реакции
  void _showReactionPicker(BuildContext context, {bool isQuick = false}) {
    final quickReactions = ['👍', '❤️', '😂', '😮', '😢', '🔥'];
    final allReactions = ['👍', '❤️', '😂', '😮', '😢', '🔥', '👏', '🎉', '🤔', '💯', '✨', '🙏', '👎', '🥰', '😡', '🤣'];
    
    if (isQuick) {
      // Быстрый выбор реакции (появляется над сообщением)
      _showQuickReactionBar(context, quickReactions);
    } else {
      // Полный выбор реакции (bottom sheet)
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (context) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'Выберите реакцию',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: allReactions
                    .map((emoji) => GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            widget.onReaction?.call(emoji);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(emoji, style: const TextStyle(fontSize: 28)),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );
    }
  }

  /// Показать быструю панель реакций
  void _showQuickReactionBar(BuildContext context, List<String> reactions) {
    final overlay = Overlay.of(context);
    final RenderBox box = context.findRenderObject() as RenderBox;
    final position = box.localToGlobal(Offset.zero);
    
    late OverlayEntry overlayEntry;
    
    overlayEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // Затемнение
          Positioned.fill(
            child: GestureDetector(
              onTap: () => overlayEntry.remove(),
              child: Container(color: Colors.transparent),
            ),
          ),
          // Панель реакций
          Positioned(
            left: isSent ? null : position.dx,
            right: isSent ? MediaQuery.of(context).size.width - position.dx - box.size.width : null,
            top: position.dy - 50,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: reactions.map((emoji) =>
                    GestureDetector(
                      onTap: () {
                        overlayEntry.remove();
                        widget.onReaction?.call(emoji);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(emoji, style: const TextStyle(fontSize: 24)),
                      ),
                    ),
                  ).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    
    overlay.insert(overlayEntry);
  }

  /// Градиент для исходящих сообщений (фиолетово-синий)
  static const _sentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF667EEA), // Фиолетовый
      Color(0xFF764BA2), // Глубокий фиолетовый
    ],
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Цвета пузыря
    final bubbleColor = isSent
        ? null // Используем градиент для исходящих
        : (isDark ? FlyerTheme.neutral800 : Colors.white);
    
    final textColor = isSent ? Colors.white : (isDark ? Colors.white : FlyerTheme.neutral900);
    final timeColor = isSent
        ? Colors.white.withValues(alpha: 0.8)
        : (isDark ? Colors.white : FlyerTheme.neutral600).withValues(alpha: 0.7);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
      child: Row(
        mainAxisAlignment: isSent ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Аватарка получателя (слева)
          if (!isSent && widget.showAvatar)
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 2),
              child: CachedAvatarImage(
                userId: widget.message.senderId,
                displayName: widget.senderName ?? 'User',
                radius: 20,
                isCircle: true,
              ),
            )
          else if (!isSent && !widget.showAvatar)
            const SizedBox(width: 48), // Отступ для выравнивания
          
          // Пузырь сообщения
          Flexible(
            child: MouseRegion(
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: GestureDetector(
                onLongPress: () {
                  // Долгое нажатие на мобильных
                  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
                    final RenderBox box = context.findRenderObject() as RenderBox;
                    final position = box.localToGlobal(Offset.zero);
                    _showContextMenu(context, position);
                  }
                },
                onSecondaryTapDown: (details) {
                  // Правый клик на ПК
                  _showContextMenu(context, details.globalPosition);
                },
                child: Stack(
                  children: [
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75,
                        minWidth: 90,
                      ),
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        gradient: isSent ? _sentGradient : null,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(isSent ? 18 : 4),
                          bottomRight: Radius.circular(isSent ? 4 : 18),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSent
                                ? const Color(0xFF667EEA).withValues(alpha: 0.3)
                                : Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Имя отправителя (для групповых чатов)
                          if (!isSent && widget.isGroup && widget.senderName != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                widget.senderName!,
                                style: TextStyle(
                                  color: _getSenderColor(widget.message.senderId),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          // Ответ на сообщение
                          if (widget.replyToMessage != null)
                            _buildReplyPreview(isDark),
                          // Текст сообщения с временем
                          _buildMessageContent(textColor, timeColor),
                          // Реакции
                          if (widget.reactions != null && widget.reactions!.isNotEmpty)
                            _buildReactions(),
                        ],
                      ),
                    ),
                    // Кнопка быстрых действий при наведении (ПК)
                    if (_isHovered && (kIsWeb || Platform.isWindows || Platform.isMacOS || Platform.isLinux))
                      Positioned(
                        top: 4,
                        right: isSent ? null : 4,
                        left: isSent ? 4 : null,
                        child: _buildQuickActions(),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Построить контент сообщения с временем внутри
  Widget _buildMessageContent(Color textColor, Color timeColor) {
    final time = _formatTime(widget.message.timestamp);
    final status = widget.message.status;
    
    // Для коротких сообщений - время в той же строке
    // Для длинных - время под текстом справа
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 60, bottom: 4),
          child: Text(
            widget.message.content,
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              height: 1.4,
            ),
          ),
        ),
        // Время и статус справа внизу
        Positioned(
          right: 0,
          bottom: 0,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                time,
                style: TextStyle(
                  color: timeColor,
                  fontSize: 12,
                ),
              ),
              if (isSent) ...[
                const SizedBox(width: 4),
                _buildStatusIcon(status, timeColor),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Построить иконку статуса
  Widget _buildStatusIcon(constants.MessageStatus status, Color color) {
    switch (status) {
      case constants.MessageStatus.sending:
        return Icon(Icons.access_time, size: 14, color: color);
      case constants.MessageStatus.sent:
        return Icon(Icons.done, size: 14, color: color);
      case constants.MessageStatus.delivered:
        return Icon(Icons.done_all, size: 14, color: color);
      case constants.MessageStatus.read:
        return const Icon(Icons.done_all, size: 14, color: Colors.blue);
      case constants.MessageStatus.failed:
      case constants.MessageStatus.rejected:
        return const Icon(Icons.error_outline, size: 14, color: Colors.red);
    }
  }

  /// Построить превью ответа
  Widget _buildReplyPreview(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isSent
            ? Colors.white.withValues(alpha: 0.15)
            : FlyerTheme.primaryBlue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border(
          left: BorderSide(
            color: isSent ? Colors.white.withValues(alpha: 0.7) : FlyerTheme.primaryBlue,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.replyToSenderName ?? 'Сообщение',
            style: TextStyle(
              color: isSent ? Colors.white : FlyerTheme.primaryBlue,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            widget.replyToMessage!.content,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isSent
                  ? Colors.white.withValues(alpha: 0.8)
                  : (isDark ? Colors.white70 : FlyerTheme.neutral600),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  /// Построить реакции
  Widget _buildReactions() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: widget.reactions!.map((reaction) =>
          GestureDetector(
            onTap: () => widget.onReaction?.call(reaction.emoji),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: reaction.isSelected
                    ? (isSent ? Colors.white.withValues(alpha: 0.25) : FlyerTheme.primaryBlue.withValues(alpha: 0.2))
                    : (isSent ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.08)),
                borderRadius: BorderRadius.circular(14),
                border: reaction.isSelected
                    ? Border.all(
                        color: isSent ? Colors.white.withValues(alpha: 0.5) : FlyerTheme.primaryBlue,
                        width: 1.5,
                      )
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(reaction.emoji, style: const TextStyle(fontSize: 16)),
                  if (reaction.count > 1) ...[
                    const SizedBox(width: 5),
                    Text(
                      '${reaction.count}',
                      style: TextStyle(
                        fontSize: 13,
                        color: isSent
                            ? Colors.white.withValues(alpha: 0.9)
                            : (reaction.isSelected ? FlyerTheme.primaryBlue : FlyerTheme.neutral600),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ).toList(),
      ),
    );
  }

  /// Построить быстрые действия при наведении
  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildQuickActionButton(Icons.reply, () => widget.onReply?.call()),
          _buildQuickActionButton(Icons.emoji_emotions_outlined, () => _showReactionPicker(context, isQuick: true)),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: 18, color: FlyerTheme.neutral600),
      ),
    );
  }

  /// Получить цвет для имени отправителя
  Color _getSenderColor(String senderId) {
    final colors = [
      Colors.red,
      Colors.pink,
      Colors.purple,
      Colors.deepPurple,
      Colors.indigo,
      Colors.blue,
      Colors.cyan,
      Colors.teal,
      Colors.green,
      Colors.orange,
    ];
    
    final hash = senderId.hashCode.abs();
    return colors[hash % colors.length];
  }

  /// Форматировать время
  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}