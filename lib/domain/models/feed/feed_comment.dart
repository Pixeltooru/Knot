import 'package:freezed_annotation/freezed_annotation.dart';

part 'feed_comment.freezed.dart';
part 'feed_comment.g.dart';

@freezed
class FeedComment with _$FeedComment {
  const factory FeedComment({
    required int id,
    required String commentId,
    required int postId,
    required int authorId,
    required String content,
    String? replyToId,
    @Default(0) int likesCount,
    @Default(0) int dislikesCount,
    @Default(false) bool userLiked,
    @Default(false) bool userDisliked,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _FeedComment;

  factory FeedComment.fromJson(Map<String, dynamic> json) =>
      _$FeedCommentFromJson(json);
}
