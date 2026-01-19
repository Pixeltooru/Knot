import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/remote/api_service.dart';
import '../../../core/utils/logger.dart';
import '../../../config.dart';
import '../../../domain/services/storage_service.dart';
import '../../widgets/cached_avatar_image.dart';

/// Экран информации о группе с красивым дизайном
class GroupInfoScreen extends ConsumerStatefulWidget {
  final ChatModel chat;

  const GroupInfoScreen({
    super.key,
    required this.chat,
  });

  @override
  ConsumerState<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends ConsumerState<GroupInfoScreen> {
  ApiService? _apiService;
  bool _isLoading = false;
  bool _isLoadingMembers = true;
  List<Map<String, dynamic>> _members = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initApiService();
  }

  Future<void> _initApiService() async {
    final dio = Dio(BaseOptions(baseUrl: AppConfig.httpBase));
    
    final storageService = StorageServiceExtended();
    final token = await storageService.getAuthToken();
    
    if (token != null) {
      dio.options.headers['Authorization'] = 'Bearer $token';
      AppLogger.d('Authorization token added to GroupInfo API service', 'GroupInfo');
    } else {
      AppLogger.w('No authorization token found for GroupInfo', 'GroupInfo');
    }
    
    setState(() {
      _apiService = ApiService(dio);
    });
    
    await _loadMembers();
  }

  Future<void> _loadMembers() async {
    if (_apiService == null) return;
    
    setState(() {
      _isLoadingMembers = true;
      _errorMessage = null;
    });
    
    try {
      final chatId = int.tryParse(widget.chat.id);
      if (chatId == null) {
        throw Exception('Invalid chat ID');
      }
      
      final members = await _apiService!.getChatMembers(chatId);
      AppLogger.d('Loaded ${members.length} members for chat $chatId', 'GroupInfo');
      
      setState(() {
        _members = members;
        _isLoadingMembers = false;
      });
    } catch (e) {
      AppLogger.e('Failed to load members', 'GroupInfo', e);
      setState(() {
        _errorMessage = 'Не удалось загрузить участников';
        _isLoadingMembers = false;
      });
    }
  }

  Future<void> _addMember(String userId) async {
    if (_apiService == null) {
      AppLogger.w('API service not initialized yet', 'GroupInfo');
      return;
    }
    
    final cleanId = userId.trim();
    if (!RegExp(r'^\d{8}$').hasMatch(cleanId)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ ID должен быть 8-значным числом'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    
    setState(() => _isLoading = true);
    try {
      await _apiService!.addChatMember({
        'chat_id': int.parse(widget.chat.id),
        'user_unique_id': cleanId,
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Участник добавлен'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadMembers();
      }
    } catch (e) {
      AppLogger.e('Failed to add member', 'GroupInfo', e);
      if (mounted) {
        String errorMsg = 'Не удалось добавить участника';
        if (e.toString().contains('404')) {
          errorMsg = 'Пользователь не найден';
        } else if (e.toString().contains('403')) {
          errorMsg = 'Недостаточно прав';
        } else if (e.toString().contains('409')) {
          errorMsg = 'Пользователь уже в группе';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ $errorMsg'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeMember(String userId) async {
    if (_apiService == null) return;
    
    setState(() => _isLoading = true);
    try {
      await _apiService!.removeChatMember({
        'chat_id': int.parse(widget.chat.id),
        'user_unique_id': userId,
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Участник удален'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadMembers();
      }
    } catch (e) {
      AppLogger.e('Failed to remove member', 'GroupInfo', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Ошибка: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAddMemberDialog() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.person_add, size: 24),
            SizedBox(width: 8),
            Text('Добавить участника'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: const InputDecoration(
                labelText: 'ID пользователя',
                hintText: '12345678',
                prefixIcon: Icon(Icons.tag),
                border: OutlineInputBorder(),
                helperText: '8-значный уникальный ID',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Введите 8-значный ID пользователя, которого хотите добавить в группу',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final userId = controller.text.trim();
              if (userId.isNotEmpty) {
                Navigator.pop(context);
                _addMember(userId);
              }
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }

  void _showRemoveMemberDialog(String userId, String userName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить участника'),
        content: Text('Удалить $userName из группы?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _removeMember(userId);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  void _showLeaveGroupDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Покинуть группу?'),
        content: const Text('Вы уверены, что хотите покинуть эту группу?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Вы покинули группу')),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Покинуть'),
          ),
        ],
      ),
    );
  }

  Widget _getRoleBadge(String role) {
    IconData icon;
    Color color;
    String label;

    switch (role) {
      case 'owner':
        icon = Icons.star;
        color = Colors.amber;
        label = 'Владелец';
        break;
      case 'admin':
        icon = Icons.shield;
        color = Colors.blue;
        label = 'Админ';
        break;
      default:
        icon = Icons.person;
        color = Colors.grey;
        label = 'Участник';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(color: color, fontSize: 12),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final memberCount = _isLoadingMembers ? widget.chat.members.length : _members.length;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Информация о группе'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoadingMembers ? null : _loadMembers,
            tooltip: 'Обновить',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadMembers,
        child: ListView(
          children: [
            // Красивый заголовок с градиентом
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Theme.of(context).colorScheme.primaryContainer,
                    Theme.of(context).colorScheme.secondaryContainer,
                  ],
                ),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Hero(
                    tag: 'chat_avatar_${widget.chat.id}',
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CachedAvatarImage(
                        userId: widget.chat.id,
                        displayName: widget.chat.name ?? 'G',
                        radius: 50,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.chat.name ?? 'Группа',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people,
                        size: 16,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$memberCount участников',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Участники секция
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Участники',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  FilledButton.icon(
                    onPressed: _isLoading ? null : _showAddMemberDialog,
                    icon: const Icon(Icons.person_add, size: 18),
                    label: const Text('Добавить'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                  ),
                ],
              ),
            ),

            // Список участников или загрузка
            if (_isLoadingMembers)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Загрузка участников...'),
                    ],
                  ),
                ),
              )
            else if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _loadMembers,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Повторить'),
                      ),
                    ],
                  ),
                ),
              )
            else if (_members.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.people_outline, size: 48, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'Нет участников',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._members.map((member) {
                final userName = member['user']?['display_name'] ?? 
                                 member['user']?['username'] ?? 
                                 'Пользователь';
                final userId = member['user']?['unique_id']?.toString() ?? '';
                final role = member['role'] ?? 'member';
                
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: CachedAvatarImage(
                      userId: userId,
                      displayName: userName,
                      radius: 20,
                    ),
                    title: Text(
                      userName,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Row(
                      children: [
                        if (userId.isNotEmpty) ...[
                          const Icon(Icons.tag, size: 12),
                          const SizedBox(width: 4),
                          Text(userId),
                          const SizedBox(width: 8),
                        ],
                        _getRoleBadge(role),
                      ],
                    ),
                    trailing: role == 'owner'
                        ? const Icon(Icons.star, color: Colors.amber)
                        : role == 'admin'
                            ? const Icon(Icons.shield, color: Colors.blue)
                            : IconButton(
                                icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                onPressed: _isLoading ? null : () {
                                  _showRemoveMemberDialog(userId, userName);
                                },
                                tooltip: 'Удалить',
                              ),
                  ),
                );
              }),

            const SizedBox(height: 16),
            const Divider(),

            // Настройки группы
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Настройки',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: const Icon(Icons.lock),
                title: const Text('Тип группы'),
                subtitle: Text(widget.chat.isPublic ? 'Публичная' : 'Приватная'),
                trailing: Chip(
                  label: Text(
                    widget.chat.isPublic ? 'Публичная' : 'Приватная',
                    style: const TextStyle(fontSize: 12),
                  ),
                  backgroundColor: widget.chat.isPublic 
                      ? Colors.green.withValues(alpha: 0.2)
                      : Colors.orange.withValues(alpha: 0.2),
                ),
              ),
            ),
            if (widget.chat.inviteCode != null && widget.chat.inviteCode!.isNotEmpty)
              Builder(
                builder: (context) {
                  // Проверяем, является ли inviteCode полным URL или просто кодом
                  final inviteCode = widget.chat.inviteCode!;
                  final isFullUrl = inviteCode.startsWith('http://') || inviteCode.startsWith('https://');
                  
                  // Извлекаем код из URL если это полный URL
                  String code = inviteCode;
                  if (isFullUrl) {
                    final uri = Uri.tryParse(inviteCode);
                    if (uri != null) {
                      // Извлекаем последний сегмент пути (код)
                      code = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : inviteCode;
                    }
                  }
                  
                  final fullUrl = isFullUrl ? inviteCode : 'https://pixeltoo.ru/join/$code';
                  final displayUrl = isFullUrl ? inviteCode.replaceAll('https://', '').replaceAll('http://', '') : 'pixeltoo.ru/join/$code';
                  
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      leading: const Icon(Icons.link),
                      title: const Text('Пригласительная ссылка'),
                      subtitle: Text(
                        displayUrl,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.copy),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: fullUrl),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('✅ Ссылка скопирована'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                            tooltip: 'Копировать',
                          ),
                          IconButton(
                            icon: const Icon(Icons.share),
                            onPressed: () {
                              SharePlus.instance.share(
                                ShareParams(
                                  text: 'Присоединяйтесь к группе "${widget.chat.name}" в pixeltoo:\n$fullUrl',
                                  subject: 'Приглашение в группу ${widget.chat.name}',
                                ),
                              );
                            },
                            tooltip: 'Поделиться',
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

            const SizedBox(height: 16),
            const Divider(),

            // Опасная зона
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Опасная зона',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.error,
                    ),
              ),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.3),
              child: ListTile(
                leading: Icon(
                  Icons.exit_to_app,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Покинуть группу',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () {
                  _showLeaveGroupDialog(context);
                },
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
