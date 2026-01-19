import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/add_contact_controller.dart';
import '../../../core/utils/logger.dart';
import '../../widgets/cached_avatar_image.dart';

/// Screen for adding contacts with phone contacts integration
class AddContactScreen extends ConsumerStatefulWidget {
  const AddContactScreen({super.key});

  @override
  ConsumerState<AddContactScreen> createState() => _AddContactScreenState();
}

class _AddContactScreenState extends ConsumerState<AddContactScreen> {
  bool _hasPermission = false;
  bool _isLoading = false;
  List<Map<String, dynamic>> _phoneContacts = [];
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    final controller = AddContactController(ref, context);
    final hasPermission = await controller.hasContactsPermission();
    setState(() => _hasPermission = hasPermission);
    
    if (hasPermission) {
      _loadPhoneContacts();
    }
  }

  Future<void> _requestPermission() async {
    final controller = AddContactController(ref, context);
    final granted = await controller.requestContactsPermission();
    
    if (granted) {
      setState(() => _hasPermission = true);
      _loadPhoneContacts();
    }
  }

  Future<void> _loadPhoneContacts() async {
    setState(() => _isLoading = true);
    
    try {
      final controller = AddContactController(ref, context);
      final contacts = await controller.loadPhoneContacts();
      setState(() {
        _phoneContacts = contacts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки контактов: $e')),
        );
      }
    }
  }

  void _showManualAddDialog() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Добавить вручную'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'ID пользователя',
                hintText: '12345678',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
            const SizedBox(height: 16),
            const Text(
              'Введите 8-значный ID пользователя',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              final userId = controller.text.trim();
              Navigator.pop(dialogContext);
              
              if (userId.isEmpty) return;
              
              final addController = AddContactController(ref, context);
              final success = await addController.addContactById(userId);
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Запрос отправлен'
                          : 'Ошибка добавления контакта',
                    ),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AddContactController(ref, context);
    final filteredContacts = controller.searchContacts(_phoneContacts, _searchQuery);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Добавить контакт'),
        actions: [
          TextButton.icon(
            onPressed: _showManualAddDialog,
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Вручную'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          if (_hasPermission)
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Поиск контактов...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                ),
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
              ),
            ),
          
          // Content
          Expanded(
            child: _buildContent(filteredContacts),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(List<Map<String, dynamic>> contacts) {
    if (!_hasPermission) {
      return _buildPermissionRequest();
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (contacts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.contacts_rounded,
              size: 80,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 24),
            Text(
              _searchQuery.isEmpty
                  ? 'Нет контактов с аккаунтом'
                  : 'Ничего не найдено',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Попробуйте добавить контакт вручную',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _showManualAddDialog,
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Добавить вручную'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return _buildContactItem(contact);
      },
    );
  }

  Widget _buildPermissionRequest() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.contacts_rounded,
              size: 100,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 32),
            Text(
              'Доступ к контактам',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Разрешите доступ к контактам телефона, чтобы найти друзей, которые уже используют приложение',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _requestPermission,
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('Предоставить доступ'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _showManualAddDialog,
              child: const Text('Добавить вручную'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactItem(Map<String, dynamic> contact) {
    final name = contact['name'] as String;
    final phone = contact['phone'] as String?;
    final hasAccount = contact['hasAccount'] as bool? ?? false;

    // Получаем userId если есть аккаунт
    final userId = contact['userId'] as String? ?? '';
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant,
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: hasAccount && userId.isNotEmpty
            ? CachedAvatarImage(
                userId: userId,
                displayName: name,
                radius: 28,
              )
            : CircleAvatar(
                radius: 28,
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: phone != null ? Text(phone) : null,
        trailing: hasAccount
            ? FilledButton(
                onPressed: () async {
                  AppLogger.ui('AddContactScreen: Add contact from phone: $name');
                  final controller = AddContactController(ref, context);
                  final success = await controller.addContactFromPhone(contact);
                  
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          success
                              ? 'Запрос отправлен'
                              : 'Ошибка добавления',
                        ),
                        backgroundColor: success ? Colors.green : Colors.red,
                      ),
                    );
                  }
                },
                child: const Text('Добавить'),
              )
            : null,
      ),
    );
  }
}
