// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'feed_post.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$AuthorInfoImpl _$$AuthorInfoImplFromJson(Map<String, dynamic> json) =>
    _$AuthorInfoImpl(
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      username: json['username'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      avatarId: json['avatarId'] as String?,
    );

Map<String, dynamic> _$$AuthorInfoImplToJson(_$AuthorInfoImpl instance) =>
    <String, dynamic>{
      'userId': instance.userId,
      'username': instance.username,
      'avatarUrl': instance.avatarUrl,
      'avatarId': instance.avatarId,
    };

_$FeedPostImpl _$$FeedPostImplFromJson(Map<String, dynamic> json) =>
    _$FeedPostImpl(
      id: (json['id'] as num?)?.toInt() ?? 0,
      postId: json['postId'] as String?,
      authorId: (json['authorId'] as num?)?.toInt() ?? 0,
      author: json['author'] == null
          ? null
          : AuthorInfo.fromJson(json['author'] as Map<String, dynamic>),
      content: json['content'] as String,
      mediaIds: (json['mediaIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      dislikesCount: (json['dislikesCount'] as num?)?.toInt() ?? 0,
      commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
      favoritesCount: (json['favoritesCount'] as num?)?.toInt() ?? 0,
      isPinned: json['isPinned'] as bool? ?? false,
      isArchived: json['isArchived'] as bool? ?? false,
      isReported: json['isReported'] as bool? ?? false,
      userLiked: json['userLiked'] as bool? ?? false,
      userDisliked: json['userDisliked'] as bool? ?? false,
      userFavorited: json['userFavorited'] as bool? ?? false,
      userHidden: json['userHidden'] as bool? ?? false,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$$FeedPostImplToJson(_$FeedPostImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'postId': instance.postId,
      'authorId': instance.authorId,
      'author': instance.author?.toJson(),
      'content': instance.content,
      'mediaIds': instance.mediaIds,
      'viewsCount': instance.viewsCount,
      'likesCount': instance.likesCount,
      'dislikesCount': instance.dislikesCount,
      'commentsCount': instance.commentsCount,
      'favoritesCount': instance.favoritesCount,
      'isPinned': instance.isPinned,
      'isArchived': instance.isArchived,
      'isReported': instance.isReported,
      'userLiked': instance.userLiked,
      'userDisliked': instance.userDisliked,
      'userFavorited': instance.userFavorited,
      'userHidden': instance.userHidden,
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };
