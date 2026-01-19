// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'feed_comment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$FeedCommentImpl _$$FeedCommentImplFromJson(Map<String, dynamic> json) =>
    _$FeedCommentImpl(
      id: (json['id'] as num).toInt(),
      commentId: json['commentId'] as String,
      postId: (json['postId'] as num).toInt(),
      authorId: (json['authorId'] as num).toInt(),
      content: json['content'] as String,
      replyToId: json['replyToId'] as String?,
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      dislikesCount: (json['dislikesCount'] as num?)?.toInt() ?? 0,
      userLiked: json['userLiked'] as bool? ?? false,
      userDisliked: json['userDisliked'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$$FeedCommentImplToJson(_$FeedCommentImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'commentId': instance.commentId,
      'postId': instance.postId,
      'authorId': instance.authorId,
      'content': instance.content,
      'replyToId': instance.replyToId,
      'likesCount': instance.likesCount,
      'dislikesCount': instance.dislikesCount,
      'userLiked': instance.userLiked,
      'userDisliked': instance.userDisliked,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
