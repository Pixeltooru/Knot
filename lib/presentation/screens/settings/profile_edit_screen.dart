import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/auth_provider.dart';
import '../../../core/utils/logger.dart';
import '../../../core/api/api.dart';
import '../../widgets/cached_avatar_image.dart';

/// Экран редактирования профиля
class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  bool _isLoading = false;
  bool _isApiInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeAndLoadProfile();
  }

  /// Инициализирует API Manager и загружает профиль
  Future<void> _initializeAndLoadProfile() async {
    try {
      // Проверяем и инициализируем API Manager если нужно
      if (!apiManager.isInitialized) {
        AppLogger.i('🚀 Initializing API Manager from ProfileEditScreen...', 'ProfileEdit');
        await apiManager.initialize();
        AppLogger.i('✅ API Manager initialized', 'ProfileEdit');
      }
      _isApiInitialized = true;
      _loadProfile();
    } catch (e) {
      AppLogger.e('Failed to initialize API Manager', 'ProfileEdit', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка инициализации: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _loadProfile() {
    final user = ref.read(authProvider).user;
    if (user != null) {
      _nameController.text = user.name;
      _nicknameController.text = user.nickname;
      _usernameController.text = user.username ?? '';
      _bioController.text = user.bio ?? '';
    }
  }

  void _showAvatarOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Выбрать из галереи'),
              onTap: () {
                Navigator.pop(context);
                _pickAvatarFromGallery();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Сделать фото'),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Удалить аватар'),
              onTap: () {
                Navigator.pop(context);
                _removeAvatar();
              },
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Отмена'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAvatarFromGallery() async {
    try {
      AppLogger.i('Opening gallery for avatar selection', 'ProfileEdit');
      
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      
      if (image != null) {
        await _uploadAvatar(image.path);
      }
    } catch (e) {
      AppLogger.e('Failed to pick avatar from gallery', 'ProfileEdit', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _takePhoto() async {
    try {
      AppLogger.i('Opening camera for avatar', 'ProfileEdit');
      
      final ImagePicker picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      
      if (photo != null) {
        await _uploadAvatar(photo.path);
      }
    } catch (e) {
      AppLogger.e('Failed to take photo', 'ProfileEdit', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _uploadAvatar(String imagePath) async {
    if (!_isApiInitialized) {
      AppLogger.e('API Manager not initialized', 'ProfileEdit');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API не инициализирован. Попробуйте позже.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    try {
      setState(() => _isLoading = true);
      
      AppLogger.i('Uploading avatar from: $imagePath', 'ProfileEdit');
      
      // Используем ProfileApi для загрузки аватара
      await apiManager.profileApi.uploadAvatar(imagePath);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Аватар загружен успешно'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      AppLogger.e('Failed to upload avatar', 'ProfileEdit', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка загрузки: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _removeAvatar() async {
    if (!_isApiInitialized) {
      AppLogger.e('API Manager not initialized', 'ProfileEdit');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API не инициализирован. Попробуйте позже.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    try {
      setState(() => _isLoading = true);
      
      AppLogger.i('Removing avatar', 'ProfileEdit');
      
      // Используем ProfileApi для удаления аватара
      await apiManager.profileApi.deleteAvatar();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🗑️ Аватар удален'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      AppLogger.e('Failed to remove avatar', 'ProfileEdit', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isApiInitialized) {
      AppLogger.e('API Manager not initialized', 'ProfileEdit');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API не инициализирован. Попробуйте позже.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Получаем CSRF токен
      final csrfToken = await apiManager.profileApi.getCsrfToken();
      
      // Обновляем профиль через ProfileApi
      await apiManager.profileApi.updateProfile(
        csrfToken: csrfToken,
        name: _nameController.text.trim(),
        bio: _bioController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Профиль обновлен')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      AppLogger.e('Failed to update profile', 'ProfileEdit', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Редактировать профиль'),
        actions: [
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _saveProfile,
              tooltip: 'Сохранить',
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Аватар - загружаем через API с кешированием
            Center(
              child: Stack(
                children: [
                  CachedAvatarImage(
                    userId: user?.uniqueId ?? '',
                    displayName: user?.displayName ?? 'U',
                    radius: 50,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.camera_alt,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                        onPressed: _showAvatarOptions,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Имя
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Имя',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите имя';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Никнейм
            TextFormField(
              controller: _nicknameController,
              decoration: const InputDecoration(
                labelText: 'Никнейм',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.alternate_email),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите никнейм';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Имя пользователя (username)
            TextFormField(
              controller: _usernameController,
              decoration: const InputDecoration(
                labelText: 'Username (необязательно)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.tag),
                hintText: '@username',
              ),
            ),
            const SizedBox(height: 16),

            // Био
            TextFormField(
              controller: _bioController,
              maxLines: 3,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'О себе (необязательно)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.info_outline),
                hintText: 'Расскажите о себе...',
              ),
            ),
            const SizedBox(height: 24),

            // Информация о пользователе
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Информация',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    _buildInfoRow('ID', user?.uniqueId ?? ''),
                    _buildInfoRow('Телефон', user?.phone ?? ''),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
