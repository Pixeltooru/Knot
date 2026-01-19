import 'package:flutter/foundation.dart';

@immutable
class Post {
  final String id;
  final String userId;
  final String content;
  final List<String> mediaUrls;
  final DateTime createdAt;
  final int likeCount;
  final int commentCount;

  const Post({
    required this.id,
    required this.userId,
    required this.content,
    this.mediaUrls = const [],
    required this.createdAt,
    this.likeCount = 0,
    this.commentCount = 0,
  });

  Post copyWith({
    String? id,
    String? userId,
    String? content,
    List<String>? mediaUrls,
    DateTime? createdAt,
    int? likeCount,
    int? commentCount,
  }) {
    return Post(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      content: content ?? this.content,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      createdAt: createdAt ?? this.createdAt,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'content': content,
      'media_urls': mediaUrls,
      'created_at': createdAt.toIso8601String(),
      'like_count': likeCount,
      'comment_count': commentCount,
    };
  }

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      content: json['content'] as String,
      mediaUrls: (json['media_urls'] as List<dynamic>? ?? []).cast<String>(),
      createdAt: DateTime.parse(json['created_at'] as String),
      likeCount: json['like_count'] as int? ?? 0,
      commentCount: json['comment_count'] as int? ?? 0,
    );
  }
}
