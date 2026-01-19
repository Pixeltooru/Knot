import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cached_avatar_image.dart';

/// Telegram-like settings screen - BEAUTIFUL VERSION
class TelegramSettingsScreen extends ConsumerWidget {
  const TelegramSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Настройки',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile section
            _buildProfileSection(context, user),
            const SizedBox(height: 24),
            
            // Chat settings
            _buildSectionHeader('Чаты'),
            _buildSettingsTile(
              'Уведомления',
              Icons.notifications,
              () => context.push('/settings/notifications'),
            ),
            _buildSettingsTile(
              'Конфиденциальность',
              Icons.privacy_tip,
              () => context.push('/settings/privacy'),
            ),
            _buildSettingsTile(
              'Хранилище',
              Icons.storage,
              () => context.push('/settings/storage'),
            ),
            const SizedBox(height: 24),
            
            // Account section
            _buildSectionHeader('Аккаунт'),
            _buildSettingsTile(
              'Безопасность',
              Icons.security,
              () => context.push('/settings/security'),
            ),
            _buildSettingsTile(
              'Активные сессии',
              Icons.devices,
              () => context.push('/settings/sessions'),
            ),
            _buildSettingsTile(
              'Заблокированные пользователи',
              Icons.block,
              () => context.push('/settings/blocked'),
            ),
            const SizedBox(height: 24),
            
            // App section
            _buildSectionHeader('Приложение'),
            _buildSettingsTile(
              'Тема',
              Icons.palette,
              () => context.push('/settings/theme'),
            ),
            _buildSettingsTile(
              'Язык',
              Icons.language,
              () => _showLanguageDialog(context),
            ),
            _buildSettingsTile(
              'О приложении',
              Icons.info,
              () => _showAboutDialog(context),
            ),
            const SizedBox(height: 24),
            
            // Logout button
            _buildLogoutButton(context, ref),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection(BuildContext context, dynamic user) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/profile'),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Avatar
                user?.uniqueId != null && user!.uniqueId.isNotEmpty
                    ? CachedAvatarImage(
                        userId: user.uniqueId,
                        displayName: user.displayName ?? 'Пользователь',
                        radius: 28,
                      )
                    : Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: _getAvatarColor(user?.uniqueId),
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: _buildAvatarPlaceholder(user),
                      ),
                const SizedBox(width: 12),
                
                // User info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.displayName ?? 'Пользователь',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '@${user?.username ?? user?.uniqueId}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Arrow
                Icon(Icons.arrow_forward_ios, color: Colors.grey[300], size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[600],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsTile(String label, IconData icon, VoidCallback onPressed) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.blue, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: Colors.grey[300], size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      width: double.infinity,
      child: Material(
        color: Colors.red,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: () => _showLogoutDialog(context, ref),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text(
                'Выход',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarPlaceholder(dynamic user) {
    final name = user?.displayName ?? 'U';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    
    return Center(
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Color _getAvatarColor(dynamic userId) {
    final colors = [
      Colors.blue[400],
      Colors.green[400],
      Colors.red[400],
      Colors.purple[400],
      Colors.orange[400],
      Colors.pink[400],
    ];
    final index = (userId?.hashCode ?? 0) % colors.length;
    return colors[index] ?? Colors.blue;
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('О приложении'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Knot Messenger'),
            const SizedBox(height: 8),
            Text(
              'Версия: 6.9.5',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              'Безопасный мессенджер с end-to-end шифрованием',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выход'),
        content: const Text('Вы уверены, что хотите выйти из аккаунта?'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              ref.read(authProvider.notifier).logout();
              context.pop();
              context.go('/login');
            },
            child: const Text('Выход', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    final languages = [
      {'code': 'ru', 'name': 'Русский', 'flag': '🇷🇺'},
      {'code': 'en', 'name': 'English', 'flag': '🇺🇸'},
      {'code': 'es', 'name': 'Español', 'flag': '🇪🇸'},
      {'code': 'de', 'name': 'Deutsch', 'flag': '🇩🇪'},
      {'code': 'fr', 'name': 'Français', 'flag': '🇫🇷'},
    ];

    String selectedLanguage = 'ru'; // По умолчанию русский

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Выберите язык'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: languages.map((lang) {
              final isSelected = selectedLanguage == lang['code'];
              return ListTile(
                leading: Text(lang['flag']!, style: const TextStyle(fontSize: 20)),
                title: Text(lang['name']!),
                trailing: isSelected
                    ? const Icon(Icons.check, color: Colors.blue)
                    : null,
                onTap: () {
                  setState(() {
                    selectedLanguage = lang['code']!;
                  });
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                // Сохранить выбранный язык в настройках
                // Здесь можно добавить логику сохранения языка в SharedPreferences или провайдер
                // Пока показываем уведомление
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Язык изменен на: ${languages.firstWhere((lang) => lang['code'] == selectedLanguage)['name']}'),
                    duration: const Duration(seconds: 2),
                  ),
                );
                context.pop();
              },
              child: const Text('Применить'),
            ),
          ],
        ),
      ),
    );
  }
}
