import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../core/di/service_locator.dart';
import '../../core/utils/logger.dart';
import '../providers/auth_provider.dart';

/// Widget для загрузки и отображения аватара пользователя через API
class AvatarImage extends ConsumerStatefulWidget {
  final String userId;
  final double radius;
  final String displayName;
  final bool isCircle;

  const AvatarImage({
    super.key,
    required this.userId,
    this.radius = 50,
    required this.displayName,
    this.isCircle = true,
  });

  @override
  ConsumerState<AvatarImage> createState() => _AvatarImageState();
}

class _AvatarImageState extends ConsumerState<AvatarImage> {
  late Future<Uint8List?> _avatarFuture;

  @override
  void initState() {
    super.initState();
    _avatarFuture = _loadAvatar();
  }

  Future<Uint8List?> _loadAvatar() async {
    try {
      final apiService = ref.read(apiServiceProvider).dio;

      // Определяем endpoint: для своего аватара используем /avatar/me (безопаснее),
      // для чужих - /avatar/{userId}
      final authState = ref.read(authProvider);
      final currentUserId = authState.user?.uniqueId;
      final endpoint = (currentUserId != null && widget.userId == currentUserId)
          ? '/avatar/me'
          : '/avatar/${widget.userId}';

      AppLogger.d('Loading avatar for user: ${widget.userId} (endpoint: $endpoint)', 'AvatarImage');

      final response = await apiService.get(
        endpoint,
        options: Options(responseType: ResponseType.json),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        
        if (data['ok'] == true && data['content'] != null) {
          // Контент возвращается как base64 строка
          final base64Content = data['content'] as String;
          final bytes = base64Decode(base64Content);
          
          AppLogger.d('✅ Avatar loaded: ${bytes.length} bytes', 'AvatarImage');
          return bytes;
        }
      }
      
      AppLogger.w('No avatar data in response', 'AvatarImage');
      return null;
    } catch (e) {
      AppLogger.w('Failed to load avatar for ${widget.userId}', 'AvatarImage', e);
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _avatarFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildPlaceholder(context);
        }

        if (snapshot.hasData && snapshot.data != null) {
          final imageData = snapshot.data!;
          
          if (widget.isCircle) {
            return CircleAvatar(
              radius: widget.radius,
              backgroundImage: MemoryImage(imageData),
            );
          } else {
            return ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                imageData,
                width: widget.radius * 2,
                height: widget.radius * 2,
                fit: BoxFit.cover,
              ),
            );
          }
        }

        // Fallback на placeholder если нет аватара
        return _buildPlaceholder(context);
      },
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    if (widget.isCircle) {
      return CircleAvatar(
        radius: widget.radius,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Text(
          widget.displayName.isNotEmpty
              ? widget.displayName[0].toUpperCase()
              : '?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onPrimaryContainer,
            fontSize: widget.radius * 0.8,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    } else {
      return Container(
        width: widget.radius * 2,
        height: widget.radius * 2,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            widget.displayName.isNotEmpty
                ? widget.displayName[0].toUpperCase()
                : '?',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontSize: widget.radius * 0.8,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }
  }
}
