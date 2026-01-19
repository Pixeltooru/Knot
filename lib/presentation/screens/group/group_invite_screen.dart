import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/logger.dart';
import '../../../core/api/api.dart';

/// Экран обработки приглашения в группу
class GroupInviteScreen extends ConsumerStatefulWidget {
  final String inviteCode;

  const GroupInviteScreen({
    required this.inviteCode,
    super.key,
  });

  @override
  ConsumerState<GroupInviteScreen> createState() => _GroupInviteScreenState();
}

class _GroupInviteScreenState extends ConsumerState<GroupInviteScreen> {
  late Future<void> _processingFuture;

  @override
  void initState() {
    super.initState();
    AppLogger.nav('📋 GroupInviteScreen initialized with code: ${widget.inviteCode}');
    _processingFuture = _processInvite();
  }

  Future<void> _processInvite() async {
    try {
      AppLogger.i('🔄 Processing group invite code: ${widget.inviteCode}', 'GroupInvite');

      // 1. Получаем информацию о приглашении
      final infoResponse = await apiManager.apiCore.dio.get(
        '/invites/info/${widget.inviteCode}',
      );
      
      final inviteInfo = infoResponse.data;
      final chatName = inviteInfo['chat_name'] ?? inviteInfo['name'] ?? 'Группа';
      final chatId = inviteInfo['chat_id'];
      final isValid = inviteInfo['is_valid'] ?? true;
      
      AppLogger.i('📋 Invite info: chatName=$chatName, chatId=$chatId, isValid=$isValid', 'GroupInvite');
      
      if (!isValid) {
        throw Exception('Приглашение недействительно или истекло');
      }
      
      // 2. Присоединяемся к группе
      final joinResponse = await apiManager.apiCore.dio.post(
        '/invites/join',
        data: {
          'code': widget.inviteCode,
        },
      );
      
      final joinedChatId = joinResponse.data['chat_id'] ?? chatId;
      final joinedChatName = joinResponse.data['chat_name'] ?? chatName;
      
      AppLogger.i('✅ Successfully joined group: $joinedChatName (ID: $joinedChatId)', 'GroupInvite');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Вы присоединились к группе "$joinedChatName"'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Переходим в чат группы
        if (joinedChatId != null) {
          context.go('/chat/$joinedChatId?name=${Uri.encodeComponent(joinedChatName)}&group=true');
        } else {
          context.go('/home');
        }
      }
    } catch (e) {
      AppLogger.e('❌ Error processing group invite', 'GroupInvite', e);
      if (mounted) {
        String errorMessage = 'Ошибка обработки приглашения';
        if (e.toString().contains('404')) {
          errorMessage = 'Приглашение не найдено';
        } else if (e.toString().contains('410')) {
          errorMessage = 'Приглашение истекло';
        } else if (e.toString().contains('409')) {
          errorMessage = 'Вы уже состоите в этой группе';
        } else if (e.toString().contains('403')) {
          errorMessage = 'Доступ запрещён';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ $errorMessage'),
            backgroundColor: Colors.red,
          ),
        );
        // Возвращаемся на главный экран при ошибке
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) context.go('/home');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Приглашение в группу'),
        centerTitle: true,
      ),
      body: Center(
        child: FutureBuilder<void>(
          future: _processingFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Обработка приглашения...\nКод: ${widget.inviteCode}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              );
            }

            if (snapshot.hasError) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Ошибка обработки приглашения',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => context.go('/home'),
                    child: const Text('Вернуться на главный экран'),
                  ),
                ],
              );
            }

            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle, size: 64, color: Colors.green),
                const SizedBox(height: 16),
                Text(
                  'Приглашение обработано',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('Перейти на главный экран'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
