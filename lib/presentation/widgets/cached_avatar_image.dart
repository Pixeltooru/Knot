import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';
import '../providers/avatar_provider.dart';

/// 🎨 Улучшенный виджет для отображения аватара с кешированием
///
/// Особенности:
/// - Сначала показывает кешированный аватар из памяти/storage
/// - Загружает новый аватар с API в фоне
/// - Обновляет UI если аватар изменился
/// - Красивый fallback с инициалами
/// - Индикатор онлайна (опционально)
class CachedAvatarImage extends ConsumerStatefulWidget {
  final String userId;
  final String displayName;
  final double radius;
  final bool isCircle;
  final bool showOnlineIndicator;
  final bool isOnline;
  final VoidCallback? onAvatarUpdated;

  const CachedAvatarImage({
    super.key,
    required this.userId,
    required this.displayName,
    this.radius = 28,
    this.isCircle = true,
    this.showOnlineIndicator = false,
    this.isOnline = false,
    this.onAvatarUpdated,
  });

  @override
  ConsumerState<CachedAvatarImage> createState() => _CachedAvatarImageState();
}

class _CachedAvatarImageState extends ConsumerState<CachedAvatarImage> {
  Uint8List? _cachedAvatar;
  bool _isLoadingFromServer = false;
  bool _hasTriedLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeAvatar();
  }

  @override
  void didUpdateWidget(CachedAvatarImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Если userId изменился, перезагружаем аватар
    if (oldWidget.userId != widget.userId) {
      _cachedAvatar = null;
      _hasTriedLoading = false;
      _initializeAvatar();
    }
  }

  /// Инициализация аватара - сначала из кеша, потом с сервера
  void _initializeAvatar() {
    // 1. Сначала проверяем кеш в памяти (StateNotifier)
    final avatarCache = ref.read(avatarCacheProvider);
    if (avatarCache.containsKey(widget.userId)) {
      _cachedAvatar = avatarCache[widget.userId];
      AppLogger.d('✅ Avatar from memory cache: ${widget.userId}', 'CachedAvatar');
    }

    // 2. Загружаем с сервера в фоне (обновит кеш)
    if (!_hasTriedLoading) {
      _loadAvatarInBackground();
    }
  }

  /// Загрузить аватар в фоне с сервера
  void _loadAvatarInBackground() {
    if (_isLoadingFromServer) return;

    _isLoadingFromServer = true;
    _hasTriedLoading = true;

    Future.microtask(() async {
      try {
        final avatarNotifier = ref.read(avatarCacheProvider.notifier);
        // getAvatar сначала проверит локальный кеш (storage), потом загрузит с сервера
        final newAvatar = await avatarNotifier.getAvatar(widget.userId);

        if (newAvatar != null && mounted) {
          // Проверяем изменился ли аватар
          if (_cachedAvatar == null || !_avatarsEqual(_cachedAvatar!, newAvatar)) {
            AppLogger.d('🔄 Avatar updated from server: ${widget.userId}', 'CachedAvatar');
            setState(() {
              _cachedAvatar = newAvatar;
            });
            widget.onAvatarUpdated?.call();
          }
        }
      } catch (e) {
        AppLogger.w('Failed to load avatar in background: ${widget.userId}', 'CachedAvatar', e);
      } finally {
        _isLoadingFromServer = false;
      }
    });
  }

  /// Сравнить два аватара
  bool _avatarsEqual(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    // Сравниваем только первые и последние байты для скорости
    if (a.length > 100) {
      for (int i = 0; i < 50; i++) {
        if (a[i] != b[i]) return false;
      }
      for (int i = a.length - 50; i < a.length; i++) {
        if (a[i] != b[i]) return false;
      }
      return true;
    }
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Получить цвет аватара на основе имени
  Color _getAvatarColor() {
    final colors = [
      const Color(0xFFE57373), // Red
      const Color(0xFFF06292), // Pink
      const Color(0xFFBA68C8), // Purple
      const Color(0xFF9575CD), // Deep Purple
      const Color(0xFF7986CB), // Indigo
      const Color(0xFF64B5F6), // Blue
      const Color(0xFF4FC3F7), // Light Blue
      const Color(0xFF4DD0E1), // Cyan
      const Color(0xFF4DB6AC), // Teal
      const Color(0xFF81C784), // Green
      const Color(0xFFAED581), // Light Green
      const Color(0xFFFFB74D), // Orange
    ];

    final hash = widget.displayName.isEmpty ? 0 : widget.displayName.codeUnitAt(0);
    return colors[hash % colors.length];
  }

  /// Построить аватар с изображением
  Widget _buildImageAvatar(Uint8List imageData) {
    if (widget.isCircle) {
      return CircleAvatar(
        radius: widget.radius,
        backgroundImage: MemoryImage(imageData),
        backgroundColor: Colors.transparent,
      );
    } else {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          imageData,
          width: widget.radius * 2,
          height: widget.radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            AppLogger.w('Failed to display avatar image', 'CachedAvatar', error);
            return _buildFallbackAvatar();
          },
        ),
      );
    }
  }

  /// Построить fallback аватар с инициалами
  Widget _buildFallbackAvatar() {
    final initial = widget.displayName.isNotEmpty
        ? widget.displayName[0].toUpperCase()
        : '?';

    if (widget.isCircle) {
      return CircleAvatar(
        radius: widget.radius,
        backgroundColor: _getAvatarColor(),
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: widget.radius * 0.7,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    } else {
      return Container(
        width: widget.radius * 2,
        height: widget.radius * 2,
        decoration: BoxDecoration(
          color: _getAvatarColor(),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            initial,
            style: TextStyle(
              color: Colors.white,
              fontSize: widget.radius * 0.7,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Слушаем изменения в кеше аватаров
    ref.listen(avatarCacheProvider, (previous, next) {
      // Если аватар для нашего userId обновился в кеше
      if (next.containsKey(widget.userId)) {
        final newAvatar = next[widget.userId];
        if (newAvatar != null && (_cachedAvatar == null || !_avatarsEqual(_cachedAvatar!, newAvatar))) {
          setState(() {
            _cachedAvatar = newAvatar;
          });
        }
      }
    });

    Widget avatarWidget;
    
    // Если есть кешированный аватар - показываем его
    if (_cachedAvatar != null) {
      avatarWidget = _buildImageAvatar(_cachedAvatar!);
    } else {
      // Показываем fallback пока загружается
      avatarWidget = _buildFallbackAvatar();
    }

    return Stack(
      children: [
        avatarWidget,
        // Индикатор онлайна
        if (widget.showOnlineIndicator && widget.isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: widget.radius * 0.45,
              height: widget.radius * 0.45,
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.4),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
