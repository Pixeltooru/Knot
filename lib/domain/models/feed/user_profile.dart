import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_profile.freezed.dart';
part 'user_profile.g.dart';

@freezed
class UserProfile with _$UserProfile {
  const factory UserProfile({
    required int userId,
    String? username,
    String? bio,
    String? website,
    String? location,
    @Default(0) int postsCount,
    @Default(0) int followersCount,
    @Default(0) int followingCount,
    @Default(0) int totalViewsCount,
    @Default(false) bool isPrivate,
    @Default(true) bool allowComments,
    @Default(false) bool isFollowing,
    @Default(false) bool isFollower,
    @Default(false) bool isBlocked,
    required DateTime createdAt,
  }) = _UserProfile;

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);
}
