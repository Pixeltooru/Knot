import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../../data/data_sources/remote/feed_api.dart';
import '../../domain/models/feed/user_profile.dart';
import '../../core/utils/logger.dart';
import 'feed_provider.dart';

part 'user_profile_provider.freezed.dart';

@freezed
class UserProfileState with _$UserProfileState {
  const factory UserProfileState({
    UserProfile? profile,
    @Default(false) bool isLoading,
    String? error,
  }) = _UserProfileState;
}

class UserProfileNotifier extends StateNotifier<UserProfileState> {
  final FeedApi feedApi;

  UserProfileNotifier({required this.feedApi})
      : super(const UserProfileState());

  /// Загружает профиль пользователя
  Future<void> loadUserProfile(int userId) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final profile = await feedApi.getUserProfile(userId);
      state = state.copyWith(
        profile: profile,
        isLoading: false,
      );
    } catch (e) {
      AppLogger.e('Failed to load user profile: $e', 'UserProfile');
      state = state.copyWith(
        isLoading: false,
        error: 'Не удалось загрузить профиль',
      );
    }
  }

  /// Загружает свой профиль
  Future<void> loadMyProfile() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final profile = await feedApi.getMyProfile();
      state = state.copyWith(
        profile: profile,
        isLoading: false,
      );
    } catch (e) {
      AppLogger.e('Failed to load my profile: $e', 'UserProfile');
      state = state.copyWith(
        isLoading: false,
        error: 'Не удалось загрузить профиль',
      );
    }
  }

  /// Обновляет свой профиль
  Future<void> updateMyProfile({
    String? bio,
    String? website,
    String? location,
    bool? isPrivate,
    bool? allowComments,
  }) async {
    try {
      final updatedProfile = await feedApi.updateMyProfile(
        bio: bio,
        website: website,
        location: location,
        isPrivate: isPrivate,
        allowComments: allowComments,
      );

      state = state.copyWith(profile: updatedProfile);
      AppLogger.i('Profile updated', 'UserProfile');
    } catch (e) {
      AppLogger.e('Failed to update profile: $e', 'UserProfile');
      rethrow;
    }
  }

  /// Подписывается на пользователя
  Future<void> followUser(int userId) async {
    try {
      await feedApi.followUser(userId);

      if (state.profile != null) {
        final updatedProfile = state.profile!.copyWith(
          isFollowing: true,
          followersCount: state.profile!.followersCount + 1,
        );
        state = state.copyWith(profile: updatedProfile);
      }

      AppLogger.i('User followed', 'UserProfile');
    } catch (e) {
      AppLogger.e('Failed to follow user: $e', 'UserProfile');
    }
  }

  /// Отписывается от пользователя
  Future<void> unfollowUser(int userId) async {
    try {
      await feedApi.unfollowUser(userId);

      if (state.profile != null) {
        final updatedProfile = state.profile!.copyWith(
          isFollowing: false,
          followersCount: state.profile!.followersCount - 1,
        );
        state = state.copyWith(profile: updatedProfile);
      }

      AppLogger.i('User unfollowed', 'UserProfile');
    } catch (e) {
      AppLogger.e('Failed to unfollow user: $e', 'UserProfile');
    }
  }
}

final userProfileProvider =
    StateNotifierProvider<UserProfileNotifier, UserProfileState>((ref) {
  // Используем feedApiProvider из feed_provider.dart
  final feedApi = ref.watch(feedApiProvider);
  return UserProfileNotifier(feedApi: feedApi);
});

// Импортируем feedApiProvider из feed_provider.dart
// import 'feed_provider.dart' для использования feedApiProvider
