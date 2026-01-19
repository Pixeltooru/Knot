import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/logger.dart';
import '../../widgets/cached_avatar_image.dart';

/// ✨ Экран истории вызовов - красивый Telegram-like дизайн
class CallHistoryScreen extends ConsumerStatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  ConsumerState<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends ConsumerState<CallHistoryScreen> {
  // Демо данные для истории вызовов
  final List<CallHistoryItem> _callHistory = [
    CallHistoryItem(
      name: 'Иван Петров',
      time: '3 мин назад',
      isOutgoing: true,
      isVideo: true,
      isActive: true,
      avatar: 'https://i.postimg.cc/g25VYN7X/user-1.png',
    ),
    CallHistoryItem(
      name: 'Мария Сидорова',
      time: '1 час назад',
      isOutgoing: false,
      isVideo: false,
      isActive: false,
      avatar: 'https://i.postimg.cc/cCsYDjvj/user-2.png',
    ),
    CallHistoryItem(
      name: 'Алексей Иванов',
      time: '2 часа назад',
      isOutgoing: true,
      isVideo: true,
      isActive: true,
      avatar: 'https://i.postimg.cc/sXC5W1s3/user-3.png',
    ),
    CallHistoryItem(
      name: 'Елена Смирнова',
      time: '5 часов назад',
      isOutgoing: false,
      isVideo: false,
      isActive: false,
      avatar: 'https://i.postimg.cc/4dvVQZxV/user-4.png',
    ),
    CallHistoryItem(
      name: 'Дмитрий Кузнецов',
      time: 'Вчера',
      isOutgoing: true,
      isVideo: true,
      isActive: false,
      avatar: 'https://i.postimg.cc/FzDSwZcK/user-5.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surface,
        centerTitle: false,
        title: Text(
          'Вызовы',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.search,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: () {
              AppLogger.i('Search calls', 'CallHistory');
            },
          ),
        ],
      ),
      body: _callHistory.isEmpty
          ? _buildEmptyState(context)
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _callHistory.length,
              itemBuilder: (context, index) {
                final call = _callHistory[index];
                return CallHistoryCard(
                  name: call.name,
                  time: call.time,
                  isActive: call.isActive,
                  isVideoCall: call.isVideo,
                  isOutgoingCall: call.isOutgoing,
                  image: call.avatar,
                  onTap: () {
                    AppLogger.i('Call tapped: ${call.name}', 'CallHistory');
                  },
                  onCallTap: () {
                    AppLogger.i('Initiating call to ${call.name}', 'CallHistory');
                  },
                );
              },
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF9D4EDD).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.call_end,
              size: 40,
              color: Color(0xFF9D4EDD),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Нет вызовов',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ваша история вызовов будет отображаться здесь',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Модель для истории вызовов
class CallHistoryItem {
  final String name;
  final String time;
  final bool isOutgoing;
  final bool isVideo;
  final bool isActive;
  final String avatar;

  CallHistoryItem({
    required this.name,
    required this.time,
    required this.isOutgoing,
    required this.isVideo,
    required this.isActive,
    required this.avatar,
  });
}

/// Карточка истории вызова
class CallHistoryCard extends StatelessWidget {
  const CallHistoryCard({
    super.key,
    required this.name,
    required this.time,
    required this.isActive,
    required this.isVideoCall,
    required this.isOutgoingCall,
    required this.image,
    required this.onTap,
    required this.onCallTap,
  });

  final String name;
  final String time;
  final String image;
  final bool isActive;
  final bool isVideoCall;
  final bool isOutgoingCall;
  final VoidCallback onTap;
  final VoidCallback onCallTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Аватар с индикатором активности - используем CachedAvatarImage
              CachedAvatarImage(
                userId: name, // Используем имя как временный ID для демо
                displayName: name,
                radius: 28,
                showOnlineIndicator: true,
                isOnline: isActive,
              ),
              const SizedBox(width: 12),
              // Информация о вызове
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          isOutgoingCall
                              ? Icons.north_east
                              : Icons.south_west,
                          size: 14,
                          color: isOutgoingCall
                              ? Theme.of(context).colorScheme.primary
                              : Colors.red,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          time,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Кнопка вызова
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: Icon(
                    isVideoCall ? Icons.videocam : Icons.call,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                  onPressed: onCallTap,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Аватар с индикатором активности - теперь использует CachedAvatarImage
class CircleAvatarWithActiveIndicator extends ConsumerWidget {
  const CircleAvatarWithActiveIndicator({
    super.key,
    this.userId,
    this.displayName,
    this.image,
    this.radius = 24,
    this.isActive,
  });

  final String? userId;
  final String? displayName;
  final String? image;
  final double? radius;
  final bool? isActive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CachedAvatarImage(
      userId: userId ?? displayName ?? '',
      displayName: displayName ?? '',
      radius: radius ?? 24,
      showOnlineIndicator: true,
      isOnline: isActive ?? false,
    );
  }
}
