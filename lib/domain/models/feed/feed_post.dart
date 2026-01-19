import 'package:freezed_annotation/freezed_annotation.dart';

part 'feed_post.freezed.dart';
part 'feed_post.g.dart';

@freezed
class AuthorInfo with _$AuthorInfo {
  const factory AuthorInfo({
    @Default(0) int userId,
    String? username,
    String? avatarUrl,
    String? avatarId,
  }) = _AuthorInfo;

  factory AuthorInfo.fromJson(Map<String, dynamic> json) =>
      _$AuthorInfoFromJson(json);
}

@freezed
class FeedPost with _$FeedPost {
  const factory FeedPost({
    @Default(0) int id,
    String? postId,
    @Default(0) int authorId,
    AuthorInfo? author,
    required String content,
    @Default([]) List<String> mediaIds,
    @Default(0) int viewsCount,
    @Default(0) int likesCount,
    @Default(0) int dislikesCount,
    @Default(0) int commentsCount,
    @Default(0) int favoritesCount,
    @Default(false) bool isPinned,
    @Default(false) bool isArchived,
    @Default(false) bool isReported,
    @Default(false) bool userLiked,
    @Default(false) bool userDisliked,
    @Default(false) bool userFavorited,
    @Default(false) bool userHidden,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _FeedPost;

  factory FeedPost.fromJson(Map<String, dynamic> json) =>
      _$FeedPostFromJson(json);
}
