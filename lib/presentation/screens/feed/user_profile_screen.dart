import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/models/feed/user_profile.dart';
import '../../providers/user_profile_provider.dart';
import '../../widgets/cached_avatar_image.dart';

/// Экран профиля пользователя
class UserProfileScreenFeed extends ConsumerStatefulWidget {
  final int userId;

  const UserProfileScreenFeed({required this.userId, super.key});

  @override
  ConsumerState<UserProfileScreenFeed> createState() =>
      _UserProfileScreenFeedState();
}

class _UserProfileScreenFeedState extends ConsumerState<UserProfileScreenFeed> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(userProfileProvider.notifier).loadUserProfile(widget.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final profileState = ref.watch(userProfileProvider);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Profile'),
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
          ),
          body: profileState.isLoading
              ? const Center(child: CircularProgressIndicator())
              : profileState.error != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 64, color: Colors.red),
                          const SizedBox(height: 16),
                          Text(profileState.error!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              ref
                                  .read(userProfileProvider.notifier)
                                  .loadUserProfile(widget.userId);
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : profileState.profile == null
                      ? const Center(child: Text('Profile not found'))
                      : _buildProfileContent(context, profileState.profile!),
        );
      },
    );
  }

  Widget _buildProfileContent(BuildContext context, UserProfile profile) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Header with avatar and stats
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                // Avatar
                CachedAvatarImage(
                  userId: profile.userId.toString(),
                  displayName: profile.username ?? 'User ${profile.userId}',
                  radius: 48,
                ),
                const SizedBox(height: 16),

                // Username
                Text(
                  profile.username ?? 'User ${profile.userId}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),

                // Bio
                if (profile.bio != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      profile.bio!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),

                const SizedBox(height: 16),

                // Stats row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatColumn(
                      count: profile.postsCount,
                      label: 'Posts',
                    ),
                    _StatColumn(
                      count: profile.followersCount,
                      label: 'Followers',
                    ),
                    _StatColumn(
                      count: profile.followingCount,
                      label: 'Following',
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Follow button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (profile.isFollowing) {
                        ref
                            .read(userProfileProvider.notifier)
                            .unfollowUser(profile.userId);
                      } else {
                        ref
                            .read(userProfileProvider.notifier)
                            .followUser(profile.userId);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: profile.isFollowing
                          ? Colors.grey.shade300
                          : Colors.blue,
                      foregroundColor: profile.isFollowing
                          ? Colors.black
                          : Colors.white,
                    ),
                    child: Text(
                      profile.isFollowing ? 'Following' : 'Follow',
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Profile details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (profile.website != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Icon(Icons.link, color: Colors.grey, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            profile.website!,
                            style: Theme.of(context).textTheme.bodyMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (profile.location != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Icon(Icons.location_on, color: Colors.grey, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          profile.location!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Icon(Icons.visibility, color: Colors.grey, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '${profile.totalViewsCount} total views',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(),

          // Privacy settings info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  profile.isPrivate ? Icons.lock : Icons.lock_open,
                  color: Colors.grey,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  profile.isPrivate ? 'Private profile' : 'Public profile',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final int count;
  final String label;

  const _StatColumn({
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          count > 999 ? '${(count / 1000).toStringAsFixed(1)}K' : '$count',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
