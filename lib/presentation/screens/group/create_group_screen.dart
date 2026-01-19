import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/logger.dart';
import '../../../core/api/api.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/cached_avatar_image.dart';
import '../../providers/contact_provider.dart';

/// ✨ Экран создания группы
class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _groupNameController = TextEditingController();
  final _groupDescController = TextEditingController();
  final Set<String> _selectedMembers = {};
  bool _isCreating = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    _groupDescController.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    if (_groupNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите название группы')),
      );
      return;
    }

    if (_selectedMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите хотя бы одного участника')),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      AppLogger.i('Creating group: ${_groupNameController.text} with ${_selectedMembers.length} members', 'CreateGroup');
      
      // Создаём группу через API
      final response = await apiManager.apiCore.dio.post(
        '/chats/create',
        data: {
          'name': _groupNameController.text.trim(),
          'description': _groupDescController.text.trim(),
          'type': 'chat',  // Сервер принимает 'chat' для групп
          'is_public': false,
          'members': _selectedMembers.toList(),
        },
      );
      
      final chatId = response.data['chat_id'] ?? response.data['id'];
      AppLogger.i('✅ Group created with ID: $chatId', 'CreateGroup');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Группа создана'),
          ),
        );
        // Переходим в созданную группу
        if (chatId != null) {
          context.go('/chat/$chatId?name=${Uri.encodeComponent(_groupNameController.text)}&group=true');
        } else {
          context.pop();
        }
      }
    } catch (e) {
      AppLogger.e('Error creating group: $e', 'CreateGroup');
      if (mounted) {
        String errorMessage = 'Ошибка создания группы';
        if (e.toString().contains('409')) {
          errorMessage = 'Группа с таким именем уже существует';
        } else if (e.toString().contains('400')) {
          errorMessage = 'Некорректные данные';
        } else if (e.toString().contains('403')) {
          errorMessage = 'Недостаточно прав для создания группы';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ $errorMessage')),
        );
      }
    } finally {
      setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final contactsState = ref.watch(contactsProvider);
    final contacts = contactsState.contacts;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          'Новая группа',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Информация о группе
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Информация о группе',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _groupNameController,
                    decoration: InputDecoration(
                      hintText: 'Название группы',
                      prefixIcon: const Icon(Icons.group),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _groupDescController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Описание группы (необязательно)',
                      prefixIcon: const Icon(Icons.description),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Выбор участников
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Участники (${_selectedMembers.length})',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_selectedMembers.isNotEmpty)
                        TextButton(
                          onPressed: () => setState(() => _selectedMembers.clear()),
                          child: const Text('Очистить'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (contacts.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Column(
                          children: [
                            Icon(Icons.people_outline, size: 48, color: Colors.grey[400]),
                            const SizedBox(height: 8),
                            Text(
                              'Нет контактов',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: contacts.length,
                      itemBuilder: (context, index) {
                        final contact = contacts[index];
                        final isSelected = _selectedMembers.contains(contact.user.uniqueId);
                        
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.blue.withValues(alpha: 0.1) : Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? Colors.blue.withValues(alpha: 0.2) : Colors.transparent,
                            ),
                          ),
                          child: CheckboxListTile(
                            value: isSelected,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedMembers.add(contact.user.uniqueId);
                                } else {
                                  _selectedMembers.remove(contact.user.uniqueId);
                                }
                              });
                            },
                            title: Text(
                              contact.user.displayName,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text('ID: ${contact.user.uniqueId}'),
                            secondary: CachedAvatarImage(
                              userId: contact.user.uniqueId,
                              displayName: contact.user.displayName,
                              radius: 20,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Кнопка создания
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GradientButton(
                label: _isCreating ? 'Создание...' : 'Создать группу',
                icon: Icons.check,
                isLoading: _isCreating,
                onPressed: _createGroup,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
