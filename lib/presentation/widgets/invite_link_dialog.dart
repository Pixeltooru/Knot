import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/deep_link_provider.dart';
import '../../core/utils/logger.dart';

/// Диалог создания пригласительной ссылки
class InviteLinkDialog extends ConsumerStatefulWidget {
  final int chatId;
  final String chatName;

  const InviteLinkDialog({
    super.key,
    required this.chatId,
    required this.chatName,
  });

  @override
  ConsumerState<InviteLinkDialog> createState() => _InviteLinkDialogState();
}

class _InviteLinkDialogState extends ConsumerState<InviteLinkDialog> {
  bool _isLoading = false;
  String? _inviteUrl;
  String? _error;
  
  final int _ttlHours = 24;
  final int _maxUses = 0;

  @override
  void initState() {
    super.initState();
    _createInviteLink();
  }

  Future<void> _createInviteLink() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final inviteHandler = ref.read(inviteHandlerProvider);
      final result = await inviteHandler.createInvite(
        chatId: widget.chatId,
        ttlMinutes: _ttlHours * 60,
        maxUses: _maxUses,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
          if (result.success) {
            _inviteUrl = result.url;
          } else {
            _error = result.error ?? 'Ошибка создания ссылки';
          }
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e('Failed to create invite link', 'InviteDialog', e, stackTrace);
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Ошибка создания ссылки: $e';
        });
      }
    }
  }

  void _copyToClipboard() {
    if (_inviteUrl != null) {
      Clipboard.setData(ClipboardData(text: _inviteUrl!));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ссылка скопирована'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _shareLink() {
    if (_inviteUrl != null) {
      // ignore: deprecated_member_use
      Share.share(
        'Присоединяйся к группе "${widget.chatName}"!\n\n$_inviteUrl',
        subject: 'Приглашение в группу ${widget.chatName}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Пригласительная ссылка'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isLoading) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              ),
            ] else if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_inviteUrl != null) ...[
              const Text(
                'Группа',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.chatName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              
              const Text(
                'Ссылка приглашения',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: theme.colorScheme.outline.withValues(alpha: 0.2),
                  ),
                ),
                child: SelectableText(
                  _inviteUrl!,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: _buildSettingCard(
                      icon: Icons.access_time,
                      label: 'Срок действия',
                      value: '$_ttlHours ч',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSettingCard(
                      icon: Icons.people,
                      label: 'Лимит',
                      value: _maxUses == 0 ? '∞' : '$_maxUses',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (_inviteUrl != null) ...[
          TextButton.icon(
            onPressed: _copyToClipboard,
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('Копировать'),
          ),
          TextButton.icon(
            onPressed: _shareLink,
            icon: const Icon(Icons.share, size: 18),
            label: const Text('Поделиться'),
          ),
        ],
        if (_error != null)
          TextButton(
            onPressed: _createInviteLink,
            child: const Text('Повторить'),
          ),
        TextButton(
          onPressed: () {
            if (context.mounted) {
              context.pop();
            }
          },
          child: const Text('Закрыть'),
        ),
      ],
    );
  }

  Widget _buildSettingCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Функция для показа диалога создания ссылки
Future<void> showInviteLinkDialog(
  BuildContext context, {
  required int chatId,
  required String chatName,
}) {
  return showDialog(
    context: context,
    builder: (context) => InviteLinkDialog(
      chatId: chatId,
      chatName: chatName,
    ),
  );
}
