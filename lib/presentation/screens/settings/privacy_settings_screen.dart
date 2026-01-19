// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/cached_avatar_image.dart';

/// Экран настроек конфиденциальности
class PrivacySettingsScreen extends ConsumerStatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  ConsumerState<PrivacySettingsScreen> createState() =>
      _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState
    extends ConsumerState<PrivacySettingsScreen> {
  String _profilePhotoVisibility = 'everyone';
  String _lastSeenVisibility = 'contacts';
  String _onlineStatusVisibility = 'everyone';
  bool _readReceipts = true;
  bool _typingIndicator = true;
  bool _twoFactorAuth = false;
  List<String> _blockedUsers = [];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _profilePhotoVisibility = prefs.getString('profile_photo_visibility') ?? 'everyone';
        _lastSeenVisibility = prefs.getString('last_seen_visibility') ?? 'contacts';
        _onlineStatusVisibility = prefs.getString('online_status_visibility') ?? 'everyone';
        _readReceipts = prefs.getBool('read_receipts') ?? true;
        _typingIndicator = prefs.getBool('typing_indicator') ?? true;
        _twoFactorAuth = prefs.getBool('two_factor_auth') ?? false;
        _blockedUsers = prefs.getStringList('blocked_users') ?? [];
      });
    }
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_photo_visibility', _profilePhotoVisibility);
    await prefs.setString('last_seen_visibility', _lastSeenVisibility);
    await prefs.setString('online_status_visibility', _onlineStatusVisibility);
    await prefs.setBool('read_receipts', _readReceipts);
    await prefs.setBool('typing_indicator', _typingIndicator);
    await prefs.setBool('two_factor_auth', _twoFactorAuth);
    await prefs.setStringList('blocked_users', _blockedUsers);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Конфиденциальность'),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.photo),
            title: const Text('Фото профиля'),
            subtitle: Text(_getVisibilityLabel(_profilePhotoVisibility)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showVisibilityDialog('profilePhoto'),
          ),
          ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('Был(а) в сети'),
            subtitle: Text(_getVisibilityLabel(_lastSeenVisibility)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showVisibilityDialog('lastSeen'),
          ),
          ListTile(
            leading: const Icon(Icons.circle),
            title: const Text('Онлайн статус'),
            subtitle: Text(_getVisibilityLabel(_onlineStatusVisibility)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showVisibilityDialog('onlineStatus'),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Отметки о прочтении'),
            subtitle: const Text('Отправлять и получать статусы прочтения'),
            value: _readReceipts,
            onChanged: (value) {
              setState(() => _readReceipts = value);
              _saveSettings();
            },
            secondary: const Icon(Icons.done_all),
          ),
          SwitchListTile(
            title: const Text('Индикатор набора'),
            subtitle: const Text('Показывать когда вы печатаете'),
            value: _typingIndicator,
            onChanged: (value) {
              setState(() => _typingIndicator = value);
              _saveSettings();
            },
            secondary: const Icon(Icons.edit),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Безопасность',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Двухфакторная аутентификация'),
            subtitle: const Text('Дополнительная защита аккаунта'),
            value: _twoFactorAuth,
            onChanged: (value) {
              setState(() => _twoFactorAuth = value);
              _saveSettings();
              if (value) {
                _showTwoFactorSetup();
              }
            },
            secondary: const Icon(Icons.security),
          ),
          if (_twoFactorAuth)
            ListTile(
              leading: const Icon(Icons.security),
              title: const Text('Управление 2FA'),
              subtitle: const Text('Настроить и управлять двухфакторной аутентификацией'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/totp/management'),
            ),
          ListTile(
            leading: const Icon(Icons.block),
            title: const Text('Заблокированные пользователи'),
            subtitle: Text('${_blockedUsers.length} пользователей заблокировано'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showBlockedUsers(),
          ),
          ListTile(
            leading: const Icon(Icons.vpn_key),
            title: const Text('Сменить пароль'),
            subtitle: const Text('Обновить пароль аккаунта'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showChangePassword(),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _exportData(),
                    icon: const Icon(Icons.download),
                    label: const Text('Экспорт данных'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _deleteAccount(),
                    icon: const Icon(Icons.delete_forever),
                    label: const Text('Удалить аккаунт'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getVisibilityLabel(String value) {
    switch (value) {
      case 'everyone':
        return 'Все';
      case 'contacts':
        return 'Мои контакты';
      case 'nobody':
        return 'Никто';
      default:
        return 'Все';
    }
  }

  void _showVisibilityDialog(String setting) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Кто может видеть'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Все'),
                leading: Radio<String>(
                  value: 'everyone',
                  groupValue: _getVisibilitySetting(setting),
                  onChanged: (_) {
                    setState(() => _setVisibilitySetting(setting, 'everyone'));
                    setDialogState(() {});
                    Navigator.pop(context);
                  },
                ),
                onTap: () {
                  setState(() => _setVisibilitySetting(setting, 'everyone'));
                  setDialogState(() {});
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Мои контакты'),
                leading: Radio<String>(
                  value: 'contacts',
                  groupValue: _getVisibilitySetting(setting),
                  onChanged: (_) {
                    setState(() => _setVisibilitySetting(setting, 'contacts'));
                    setDialogState(() {});
                    Navigator.pop(context);
                  },
                ),
                onTap: () {
                  setState(() => _setVisibilitySetting(setting, 'contacts'));
                  setDialogState(() {});
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Никто'),
                leading: Radio<String>(
                  value: 'nobody',
                  groupValue: _getVisibilitySetting(setting),
                  onChanged: (_) {
                    setState(() => _setVisibilitySetting(setting, 'nobody'));
                    setDialogState(() {});
                    Navigator.pop(context);
                  },
                ),
                onTap: () {
                  setState(() => _setVisibilitySetting(setting, 'nobody'));
                  setDialogState(() {});
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getVisibilitySetting(String setting) {
    switch (setting) {
      case 'profilePhoto':
        return _profilePhotoVisibility;
      case 'lastSeen':
        return _lastSeenVisibility;
      case 'onlineStatus':
        return _onlineStatusVisibility;
      default:
        return 'everyone';
    }
  }

  void _setVisibilitySetting(String setting, String value) {
    switch (setting) {
      case 'profilePhoto':
        _profilePhotoVisibility = value;
        break;
      case 'lastSeen':
        _lastSeenVisibility = value;
        break;
      case 'onlineStatus':
        _onlineStatusVisibility = value;
        break;
    }
    _saveSettings();
  }

  void _showTwoFactorSetup() {
    context.push('/totp/setup');
  }

  void _showBlockedUsers() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Заблокированные пользователи'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: _blockedUsers.isEmpty
              ? const Center(
                  child: Text('Нет заблокированных пользователей'),
                )
              : ListView.builder(
                  itemCount: _blockedUsers.length,
                  itemBuilder: (context, index) {
                    final user = _blockedUsers[index];
                    return ListTile(
                      leading: CachedAvatarImage(
                        userId: user,
                        displayName: user,
                        radius: 20,
                      ),
                      title: Text(user),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () {
                          setState(() {
                            _blockedUsers.removeAt(index);
                          });
                          _saveSettings();
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$user разблокирован')),
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  void _showChangePassword() {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Сменить пароль'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Текущий пароль',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: newPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Новый пароль',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: confirmPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Подтвердите новый пароль',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              if (newPasswordController.text != confirmPasswordController.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Пароли не совпадают')),
                );
                return;
              }
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Пароль будет изменен в следующих версиях')),
              );
            },
            child: const Text('Изменить'),
          ),
        ],
      ),
    );
  }

  void _exportData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Экспорт данных'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Будут экспортированы:'),
            SizedBox(height: 8),
            Text('• Сообщения и медиафайлы'),
            Text('• Список контактов'),
            Text('• Настройки приложения'),
            SizedBox(height: 16),
            Text('Экспорт может занять несколько минут.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Экспорт данных будет доступен в следующих версиях'),
                  duration: Duration(seconds: 3),
                ),
              );
            },
            child: const Text('Экспортировать'),
          ),
        ],
      ),
    );
  }

  void _deleteAccount() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить аккаунт'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ВНИМАНИЕ!',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text('Удаление аккаунта приведет к:'),
            SizedBox(height: 8),
            Text('• Полной потере всех данных'),
            Text('• Удалению всех сообщений'),
            Text('• Невозможности восстановления'),
            SizedBox(height: 16),
            Text('Это действие необратимо!'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showFinalDeleteConfirmation();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Продолжить'),
          ),
        ],
      ),
    );
  }

  void _showFinalDeleteConfirmation() {
    final confirmController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Подтверждение удаления'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Введите "УДАЛИТЬ" для подтверждения:'),
            const SizedBox(height: 16),
            TextField(
              controller: confirmController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'УДАЛИТЬ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              if (confirmController.text == 'УДАЛИТЬ') {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Удаление аккаунта будет доступно в следующих версиях'),
                    backgroundColor: Colors.red,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Неверный текст подтверждения')),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('УДАЛИТЬ АККАУНТ'),
          ),
        ],
      ),
    );
  }
}
