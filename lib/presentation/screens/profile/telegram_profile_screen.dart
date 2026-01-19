import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/utils/logger.dart';
import '../../../core/services/app_version_service.dart';
import '../../../core/api/api.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cached_avatar_image.dart';

/// Telegram-like profile screen - BEAUTIFUL VERSION
/// Поддерживает просмотр как своего профиля, так и профиля другого пользователя
class TelegramProfileScreen extends ConsumerStatefulWidget {
  /// ID пользователя для просмотра (null = свой профиль)
  final String? userId;
  
  const TelegramProfileScreen({super.key, this.userId});

  @override
  ConsumerState<TelegramProfileScreen> createState() => _TelegramProfileScreenState();
}

class _TelegramProfileScreenState extends ConsumerState<TelegramProfileScreen> {
  Map<String, dynamic>? _otherUserProfile;
  bool _isLoading = false;
  String? _error;
  
  /// Проверяет, просматриваем ли мы свой профиль
  bool get _isOwnProfile => widget.userId == null;

  @override
  void initState() {
    super.initState();
    if (!_isOwnProfile) {
      _loadOtherUserProfile();
    }
  }
  
  /// Загружает профиль другого пользователя
  Future<void> _loadOtherUserProfile() async {
    if (widget.userId == null) return;
    
    setState(() {
      _isLoading = true;
      _error = null;
    });
    
    try {
      AppLogger.i('Loading profile for user: ${widget.userId}', 'Profile');
      
      final response = await apiManager.apiCore.dio.get(
        '/users/${widget.userId}/profile',
      );
      
      setState(() {
        _otherUserProfile = response.data as Map<String, dynamic>?;
        _isLoading = false;
      });
      
      AppLogger.i('✅ Profile loaded successfully', 'Profile');
    } catch (e) {
      AppLogger.e('Failed to load user profile', 'Profile', e);
      setState(() {
        _error = 'Не удалось загрузить профиль';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Если просматриваем свой профиль
    if (_isOwnProfile) {
      final authState = ref.watch(authProvider);
      final user = authState.user;

      if (user == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Профиль')),
          body: const Center(child: Text('Пользователь не авторизован')),
        );
      }
      
      return _buildProfileScaffold(
        user: user,
        isOwnProfile: true,
      );
    }
    
    // Если просматриваем профиль другого пользователя
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Профиль')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Профиль')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(_error!, style: TextStyle(color: Colors.grey[600])),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadOtherUserProfile,
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }
    
    if (_otherUserProfile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Профиль')),
        body: const Center(child: Text('Профиль не найден')),
      );
    }
    
    return _buildProfileScaffold(
      user: _OtherUserWrapper(_otherUserProfile!),
      isOwnProfile: false,
    );
  }
  
  Widget _buildProfileScaffold({required dynamic user, required bool isOwnProfile}) {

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
        title: Text(
          isOwnProfile ? 'Профиль' : 'Профиль пользователя',
          style: const TextStyle(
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
            // Header with avatar and user info
            _buildProfileHeader(user),
            const SizedBox(height: 24),
            
            // User info section
            _buildInfoSection(user, isOwnProfile),
            const SizedBox(height: 24),
            
            // Actions section - только для своего профиля
            if (isOwnProfile) ...[
              _buildActionsSection(context, ref),
              const SizedBox(height: 24),
              
              // Settings section
              _buildSettingsSection(context),
              const SizedBox(height: 24),
            ] else ...[
              // Действия для чужого профиля
              _buildOtherUserActionsSection(context, user),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }
  
  /// Действия для профиля другого пользователя
  Widget _buildOtherUserActionsSection(BuildContext context, dynamic user) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _buildActionButton(
            'Написать сообщение',
            Icons.message,
            () {
              final uniqueId = user.uniqueId?.toString() ?? widget.userId ?? '';
              context.push('/chat/$uniqueId?name=${Uri.encodeComponent(user.displayName ?? 'Пользователь')}');
            },
          ),
          const SizedBox(height: 8),
          _buildActionButton(
            'Добавить в контакты',
            Icons.person_add,
            () => _addToContacts(context, user),
          ),
          const SizedBox(height: 8),
          _buildActionButton(
            'Заблокировать',
            Icons.block,
            () => _blockUser(context, user),
            isDestructive: true,
          ),
        ],
      ),
    );
  }
  
  /// Добавить пользователя в контакты
  Future<void> _addToContacts(BuildContext context, dynamic user) async {
    try {
      final uniqueId = user.uniqueId?.toString() ?? widget.userId ?? '';
      
      await apiManager.apiCore.dio.post(
        '/contacts/add',
        data: {'target_id': uniqueId},
      );
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Запрос на добавление отправлен'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      AppLogger.e('Failed to add contact', 'Profile', e);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  /// Заблокировать пользователя
  Future<void> _blockUser(BuildContext context, dynamic user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Заблокировать пользователя?'),
        content: Text('Вы уверены, что хотите заблокировать ${user.displayName ?? 'этого пользователя'}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Заблокировать'),
          ),
        ],
      ),
    );
    
    if (confirmed != true) return;
    
    try {
      final uniqueId = user.uniqueId?.toString() ?? widget.userId ?? '';
      
      await apiManager.apiCore.dio.post(
        '/users/block',
        data: {'target_id': uniqueId},
      );
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Пользователь заблокирован'),
            backgroundColor: Colors.orange,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      AppLogger.e('Failed to block user', 'Profile', e);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildProfileHeader(dynamic user) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          // Avatar
          Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: CachedAvatarImage(
              userId: user.uniqueId,
              displayName: user.displayName ?? 'Пользователь',
              radius: 60,
            ),
          ),
          const SizedBox(height: 16),
          
          // Name
          Text(
            user.displayName ?? 'Неизвестный пользователь',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          
          // Username
          Text(
            '@${user.username ?? user.uniqueId}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(dynamic user, bool isOwnProfile) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Телефон и email показываем только для своего профиля
          if (isOwnProfile) ...[
            _buildInfoTile('Номер телефона', user.phoneNumber ?? 'Не указан'),
            Divider(height: 1, color: Colors.grey[200]),
            _buildInfoTile('Email', user.email ?? 'Не указан'),
            Divider(height: 1, color: Colors.grey[200]),
          ],
          _buildInfoTile('ID пользователя', user.uniqueId?.toString() ?? 'Неизвестно'),
          if (user.bio != null && (user.bio as String).isNotEmpty) ...[
            Divider(height: 1, color: Colors.grey[200]),
            _buildInfoTile('О себе', user.bio as String),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsSection(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _buildActionButton(
            'Редактировать профиль',
            Icons.edit,
            () => context.push('/settings/profile/edit'),
          ),
          const SizedBox(height: 8),
          _buildActionButton(
            'Изменить пароль',
            Icons.lock,
            () => context.push('/settings/security'),
          ),
          const SizedBox(height: 8),
          _buildActionButton(
            'Загрузить аватар',
            Icons.camera_alt,
            () => _showAvatarUploadDialog(context, ref),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(String label, IconData icon, VoidCallback onPressed, {bool isDestructive = false}) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[200]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(icon, color: isDestructive ? Colors.red : Colors.blue, size: 20),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  color: isDestructive ? Colors.red : Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Icon(Icons.arrow_forward_ios, color: Colors.grey[300], size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsSection(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Настройки',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
          ),
          _buildSettingsTile(
            'Конфиденциальность',
            Icons.privacy_tip,
            () => context.push('/settings/privacy'),
          ),
          _buildSettingsTile(
            'Уведомления',
            Icons.notifications,
            () => context.push('/settings/notifications'),
          ),
          _buildSettingsTile(
            'Безопасность',
            Icons.security,
            () => context.push('/settings/security'),
          ),
          _buildSettingsTile(
            'Хранилище',
            Icons.storage,
            () => context.push('/settings/storage'),
          ),
          _buildSettingsTile(
            'О приложении',
            Icons.info,
            () => _showAboutDialog(context),
          ),
        ],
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
              Icon(icon, color: Colors.blue, size: 20),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Icon(Icons.arrow_forward_ios, color: Colors.grey[300], size: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Показать диалог загрузки аватара
  void _showAvatarUploadDialog(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.blue),
                title: const Text('Сделать фото'),
                onTap: () async {
                  Navigator.pop(context);
                  await _pickAndUploadAvatar(context, ref, ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.blue),
                title: const Text('Выбрать из галереи'),
                onTap: () async {
                  Navigator.pop(context);
                  await _pickAndUploadAvatar(context, ref, ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Удалить аватар', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  await _deleteAvatar(context, ref);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Выбрать и загрузить аватар
  Future<void> _pickAndUploadAvatar(BuildContext context, WidgetRef ref, ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      // Показываем индикатор загрузки
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
                SizedBox(width: 16),
                Text('Загрузка аватара...'),
              ],
            ),
            duration: Duration(seconds: 30),
          ),
        );
      }

      // Загружаем аватар через API
      final authNotifier = ref.read(authProvider.notifier);
      await authNotifier.uploadAvatar(pickedFile.path);

      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Аватар успешно обновлен'),
            backgroundColor: Colors.green,
          ),
        );
      }

      AppLogger.i('✅ Avatar uploaded successfully', 'Profile');
    } catch (e) {
      AppLogger.e('Failed to upload avatar', 'Profile', e);
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка загрузки аватара: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Удалить аватар
  Future<void> _deleteAvatar(BuildContext context, WidgetRef ref) async {
    try {
      // Удаление аватара - загружаем пустой аватар
      final authNotifier = ref.read(authProvider.notifier);
      await authNotifier.uploadAvatar(''); // Пустой путь для удаления

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Аватар удален'),
            backgroundColor: Colors.green,
          ),
        );
      }

      AppLogger.i('✅ Avatar deleted successfully', 'Profile');
    } catch (e) {
      AppLogger.e('Failed to delete avatar', 'Profile', e);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка удаления аватара: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Показать диалог "О приложении"
  void _showAboutDialog(BuildContext context) {
    final version = AppVersionService.getCachedVersion();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.chat_bubble, color: Colors.blue, size: 28),
            ),
            const SizedBox(width: 16),
            const Text('Knot Messenger'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAboutRow('Версия', version ?? 'Неизвестно'),
            const SizedBox(height: 8),
            _buildAboutRow('Разработчик', 'PixelToo'),
            const SizedBox(height: 8),
            _buildAboutRow('Год', '2024'),
            const SizedBox(height: 16),
            const Text(
              'Безопасный мессенджер с end-to-end шифрованием для защиты вашей переписки.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600])),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

/// Обёртка для данных профиля другого пользователя
/// Предоставляет единый интерфейс для доступа к полям профиля
class _OtherUserWrapper {
  final Map<String, dynamic> _data;
  
  _OtherUserWrapper(this._data);
  
  /// Уникальный ID пользователя
  dynamic get uniqueId => _data['unique_id'] ?? _data['uniqueId'] ?? _data['id'];
  
  /// Отображаемое имя
  String? get displayName => _data['display_name'] ?? _data['displayName'] ?? _data['name'];
  
  /// Имя пользователя (username)
  String? get username => _data['username'];
  
  /// Номер телефона (обычно скрыт для других пользователей)
  String? get phoneNumber => _data['phone_number'] ?? _data['phoneNumber'];
  
  /// Email (обычно скрыт для других пользователей)
  String? get email => _data['email'];
  
  /// Описание профиля (bio)
  String? get bio => _data['bio'] ?? _data['about'];
  
  /// Аватар URL
  String? get avatarUrl => _data['avatar_url'] ?? _data['avatarUrl'] ?? _data['avatar'];
  
  /// Статус онлайн
  bool get isOnline => _data['is_online'] ?? _data['isOnline'] ?? false;
  
  /// Последний раз онлайн
  DateTime? get lastSeen {
    final lastSeenStr = _data['last_seen'] ?? _data['lastSeen'];
    if (lastSeenStr == null) return null;
    if (lastSeenStr is DateTime) return lastSeenStr;
    return DateTime.tryParse(lastSeenStr.toString());
  }
}
