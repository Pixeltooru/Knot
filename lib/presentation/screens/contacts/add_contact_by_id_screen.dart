import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/logger.dart';
import '../../../core/di/service_locator.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/cached_avatar_image.dart';

/// ✨ Экран добавления контакта по ID - красивый дизайн
class AddContactByIdScreen extends ConsumerStatefulWidget {
  const AddContactByIdScreen({super.key});

  @override
  ConsumerState<AddContactByIdScreen> createState() => _AddContactByIdScreenState();
}

class _AddContactByIdScreenState extends ConsumerState<AddContactByIdScreen> {
  final _idController = TextEditingController();
  bool _isLoading = false;
  String? _error;
  dynamic _foundContact;

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  Future<void> _searchByUserId(String userId) async {
    if (userId.isEmpty) {
      setState(() {
        _foundContact = null;
        _error = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _foundContact = null;
    });

    try {
      AppLogger.i('Searching user by ID: $userId', 'AddContact');
      
      // 🔍 Если ID выглядит как полный ID (только цифры) - сразу отправляем подписку
      // Иначе ищем пользователя через API
      if (RegExp(r'^\d+$').hasMatch(userId)) {
        // Полный ID - показываем контакт и предлагаем подписаться
        setState(() {
          _foundContact = {
            'userId': userId,
            'name': userId,
            'username': '@$userId',
            'status': 'неизвестно',
          };
          _isLoading = false;
        });
        AppLogger.i('Full ID detected, showing contact: $userId', 'AddContact');
      } else {
        // Частичный поиск - используем API через провайдер
        // Получаем ApiService из провайдера (с авторизацией)
        final apiService = ref.read(apiServiceProvider);
        
        // Пытаемся получить статус пользователя
        try {
          final response = await apiService.getUserStatuses([userId]);
          
          if (response.isNotEmpty) {
            final userStatus = response.first;
            setState(() {
              _foundContact = {
                'userId': userStatus.userId,
                'name': userStatus.userId,
                'username': '@${userStatus.userId}',
                'status': userStatus.isOnline ? 'онлайн' : 'офлайн',
                'customStatus': userStatus.customStatus,
              };
              _isLoading = false;
            });
          } else {
            setState(() {
              _error = 'Пользователь не найден';
              _isLoading = false;
            });
          }
        } catch (apiError) {
          // Если API ошибка - всё равно показываем контакт с введённым ID
          AppLogger.w('API search failed, showing contact anyway: $apiError', 'AddContact');
          setState(() {
            _foundContact = {
              'userId': userId,
              'name': userId,
              'username': '@$userId',
              'status': 'неизвестно',
            };
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      AppLogger.e('Search error: $e', 'AddContact');
      setState(() {
        _error = 'Ошибка поиска: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _sendSubscriptionRequest(String userId) async {
    try {
      setState(() => _isLoading = true);
      
      AppLogger.i('Sending subscription request to user: $userId', 'AddContact');
      
      // 📤 Реальная отправка запроса на подписку через API (с авторизацией)
      final apiService = ref.read(apiServiceProvider);
      
      // Получаем CSRF токен
      final csrfResponse = await apiService.getCsrfToken();
      final csrfToken = csrfResponse['csrf_token'] as String?;
      
      // Отправляем запрос на подписку
      await apiService.subscribe({
        'target_id': userId,
        'secret': false,
        'csrf_token': csrfToken ?? '',
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Запрос на подписку отправлен'),
            duration: Duration(seconds: 2),
          ),
        );
        _idController.clear();
        setState(() {
          _foundContact = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      AppLogger.e('Error sending subscription request: $e', 'AddContact');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Ошибка: ${e.toString()}')),
        );
        setState(() => _isLoading = false);
      }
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
          'Добавить контакт',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Инструкция
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF9D4EDD).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF9D4EDD).withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline, color: Color(0xFF9D4EDD), size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Как добавить контакт',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF9D4EDD),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Введите уникальный ID пользователя, чтобы найти его и отправить запрос на подписку.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Поле ввода ID
              Text(
                'ID пользователя',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _idController,
                onChanged: (value) {
                  setState(() {});
                },
                decoration: InputDecoration(
                  hintText: 'Введите ID (например: 12345678)',
                  prefixIcon: const Icon(Icons.tag),
                  suffixIcon: _idController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _idController.clear();
                            setState(() {
                              _foundContact = null;
                              _error = null;
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isLoading ? null : () => _searchByUserId(_idController.text),
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: Text(_isLoading ? 'Поиск...' : 'Найти пользователя'),
                ),
              ),
              const SizedBox(height: 24),
              // Результаты поиска
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_foundContact != null) ...[
                Text(
                  'Найденный пользователь',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CachedAvatarImage(
                            userId: _foundContact['userId'] ?? '',
                            displayName: _foundContact['name'] ?? 'U',
                            radius: 30,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _foundContact['name'] ?? 'Unknown',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _foundContact['username'] ?? '',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '● ${_foundContact['status'] ?? 'offline'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.green[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      GradientButton(
                        label: _isLoading ? 'Отправка...' : 'Отправить запрос',
                        icon: Icons.person_add,
                        isLoading: _isLoading,
                        onPressed: () => _sendSubscriptionRequest(_foundContact['userId']),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
