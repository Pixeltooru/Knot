import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/logger.dart';
import '../../../core/api/api.dart';
import '../../widgets/gradient_button.dart';

/// ✨ Экран создания публичного чата - красивый дизайн
class CreatePublicChatScreen extends ConsumerStatefulWidget {
  const CreatePublicChatScreen({super.key});

  @override
  ConsumerState<CreatePublicChatScreen> createState() => _CreatePublicChatScreenState();
}

class _CreatePublicChatScreenState extends ConsumerState<CreatePublicChatScreen> {
  final _chatNameController = TextEditingController();
  final _chatDescController = TextEditingController();
  final _chatUsernameController = TextEditingController();
  bool _isCreating = false;
  String _selectedCategory = 'Общее';

  final List<String> _categories = [
    'Общее',
    'Технология',
    'Бизнес',
    'Развлечение',
    'Образование',
    'Спорт',
    'Музыка',
    'Другое',
  ];

  @override
  void dispose() {
    _chatNameController.dispose();
    _chatDescController.dispose();
    _chatUsernameController.dispose();
    super.dispose();
  }

  Future<void> _createPublicChat() async {
    if (_chatNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите название канала')),
      );
      return;
    }

    if (_chatUsernameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите уникальное имя канала')),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      AppLogger.i('Creating public chat: ${_chatNameController.text}', 'CreatePublicChat');
      
      // Создаём публичный чат через API
      final response = await apiManager.apiCore.dio.post(
        '/chats/create',
        data: {
          'name': _chatNameController.text.trim(),
          'username': _chatUsernameController.text.trim(),
          'description': _chatDescController.text.trim(),
          'category': _selectedCategory,
          'is_public': true,
          'type': 'channel',
        },
      );
      
      final chatId = response.data['chat_id'] ?? response.data['id'];
      AppLogger.i('✅ Public chat created with ID: $chatId', 'CreatePublicChat');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Канал создан')),
        );
        // Переходим в созданный чат
        if (chatId != null) {
          context.go('/chat/$chatId?name=${Uri.encodeComponent(_chatNameController.text)}&group=true');
        } else {
          context.pop();
        }
      }
    } catch (e) {
      AppLogger.e('Error creating public chat: $e', 'CreatePublicChat');
      if (mounted) {
        String errorMessage = 'Ошибка создания канала';
        if (e.toString().contains('409')) {
          errorMessage = 'Канал с таким именем уже существует';
        } else if (e.toString().contains('400')) {
          errorMessage = 'Некорректные данные';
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
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          'Новый публичный чат',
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
            // Основная информация
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Основная информация',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _chatNameController,
                    decoration: InputDecoration(
                      hintText: 'Название канала',
                      prefixIcon: const Icon(Icons.public),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _chatUsernameController,
                    decoration: InputDecoration(
                      hintText: 'Уникальное имя (@username)',
                      prefixIcon: const Icon(Icons.tag),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _chatDescController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Описание канала',
                      prefixIcon: const Icon(Icons.description),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Категория
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Категория',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categories.map((category) {
                      final isSelected = _selectedCategory == category;
                      return FilterChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() => _selectedCategory = category);
                        },
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        selectedColor: const Color(0xFF9D4EDD).withValues(alpha: 0.2),
                        side: BorderSide(
                          color: isSelected ? const Color(0xFF9D4EDD) : Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Параметры
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Параметры',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Требовать одобрение сообщений'),
                    subtitle: const Text('Модератор одобряет каждое сообщение'),
                    value: false,
                    onChanged: (value) {},
                  ),
                  SwitchListTile(
                    title: const Text('Разрешить комментарии'),
                    subtitle: const Text('Пользователи могут комментировать посты'),
                    value: true,
                    onChanged: (value) {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Кнопка создания
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GradientButton(
                label: _isCreating ? 'Создание...' : 'Создать канал',
                icon: Icons.check,
                isLoading: _isCreating,
                onPressed: _createPublicChat,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
