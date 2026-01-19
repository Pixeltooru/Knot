// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'feed_comment.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

FeedComment _$FeedCommentFromJson(Map<String, dynamic> json) {
  return _FeedComment.fromJson(json);
}

/// @nodoc
mixin _$FeedComment {
  int get id => throw _privateConstructorUsedError;
  String get commentId => throw _privateConstructorUsedError;
  int get postId => throw _privateConstructorUsedError;
  int get authorId => throw _privateConstructorUsedError;
  String get content => throw _privateConstructorUsedError;
  String? get replyToId => throw _privateConstructorUsedError;
  int get likesCount => throw _privateConstructorUsedError;
  int get dislikesCount => throw _privateConstructorUsedError;
  bool get userLiked => throw _privateConstructorUsedError;
  bool get userDisliked => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;
  DateTime get updatedAt => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $FeedCommentCopyWith<FeedComment> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $FeedCommentCopyWith<$Res> {
  factory $FeedCommentCopyWith(
          FeedComment value, $Res Function(FeedComment) then) =
      _$FeedCommentCopyWithImpl<$Res, FeedComment>;
  @useResult
  $Res call(
      {int id,
      String commentId,
      int postId,
      int authorId,
      String content,
      String? replyToId,
      int likesCount,
      int dislikesCount,
      bool userLiked,
      bool userDisliked,
      DateTime createdAt,
      DateTime updatedAt});
}

/// @nodoc
class _$FeedCommentCopyWithImpl<$Res, $Val extends FeedComment>
    implements $FeedCommentCopyWith<$Res> {
  _$FeedCommentCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? commentId = null,
    Object? postId = null,
    Object? authorId = null,
    Object? content = null,
    Object? replyToId = freezed,
    Object? likesCount = null,
    Object? dislikesCount = null,
    Object? userLiked = null,
    Object? userDisliked = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      commentId: null == commentId
          ? _value.commentId
          : commentId // ignore: cast_nullable_to_non_nullable
              as String,
      postId: null == postId
          ? _value.postId
          : postId // ignore: cast_nullable_to_non_nullable
              as int,
      authorId: null == authorId
          ? _value.authorId
          : authorId // ignore: cast_nullable_to_non_nullable
              as int,
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      replyToId: freezed == replyToId
          ? _value.replyToId
          : replyToId // ignore: cast_nullable_to_non_nullable
              as String?,
      likesCount: null == likesCount
          ? _value.likesCount
          : likesCount // ignore: cast_nullable_to_non_nullable
              as int,
      dislikesCount: null == dislikesCount
          ? _value.dislikesCount
          : dislikesCount // ignore: cast_nullable_to_non_nullable
              as int,
      userLiked: null == userLiked
          ? _value.userLiked
          : userLiked // ignore: cast_nullable_to_non_nullable
              as bool,
      userDisliked: null == userDisliked
          ? _value.userDisliked
          : userDisliked // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: null == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      updatedAt: null == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$FeedCommentImplCopyWith<$Res>
    implements $FeedCommentCopyWith<$Res> {
  factory _$$FeedCommentImplCopyWith(
          _$FeedCommentImpl value, $Res Function(_$FeedCommentImpl) then) =
      __$$FeedCommentImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int id,
      String commentId,
      int postId,
      int authorId,
      String content,
      String? replyToId,
      int likesCount,
      int dislikesCount,
      bool userLiked,
      bool userDisliked,
      DateTime createdAt,
      DateTime updatedAt});
}

/// @nodoc
class __$$FeedCommentImplCopyWithImpl<$Res>
    extends _$FeedCommentCopyWithImpl<$Res, _$FeedCommentImpl>
    implements _$$FeedCommentImplCopyWith<$Res> {
  __$$FeedCommentImplCopyWithImpl(
      _$FeedCommentImpl _value, $Res Function(_$FeedCommentImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? commentId = null,
    Object? postId = null,
    Object? authorId = null,
    Object? content = null,
    Object? replyToId = freezed,
    Object? likesCount = null,
    Object? dislikesCount = null,
    Object? userLiked = null,
    Object? userDisliked = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(_$FeedCommentImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      commentId: null == commentId
          ? _value.commentId
          : commentId // ignore: cast_nullable_to_non_nullable
              as String,
      postId: null == postId
          ? _value.postId
          : postId // ignore: cast_nullable_to_non_nullable
              as int,
      authorId: null == authorId
          ? _value.authorId
          : authorId // ignore: cast_nullable_to_non_nullable
              as int,
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      replyToId: freezed == replyToId
          ? _value.replyToId
          : replyToId // ignore: cast_nullable_to_non_nullable
              as String?,
      likesCount: null == likesCount
          ? _value.likesCount
          : likesCount // ignore: cast_nullable_to_non_nullable
              as int,
      dislikesCount: null == dislikesCount
          ? _value.dislikesCount
          : dislikesCount // ignore: cast_nullable_to_non_nullable
              as int,
      userLiked: null == userLiked
          ? _value.userLiked
          : userLiked // ignore: cast_nullable_to_non_nullable
              as bool,
      userDisliked: null == userDisliked
          ? _value.userDisliked
          : userDisliked // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: null == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      updatedAt: null == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$FeedCommentImpl implements _FeedComment {
  const _$FeedCommentImpl(
      {required this.id,
      required this.commentId,
      required this.postId,
      required this.authorId,
      required this.content,
      this.replyToId,
      this.likesCount = 0,
      this.dislikesCount = 0,
      this.userLiked = false,
      this.userDisliked = false,
      required this.createdAt,
      required this.updatedAt});

  factory _$FeedCommentImpl.fromJson(Map<String, dynamic> json) =>
      _$$FeedCommentImplFromJson(json);

  @override
  final int id;
  @override
  final String commentId;
  @override
  final int postId;
  @override
  final int authorId;
  @override
  final String content;
  @override
  final String? replyToId;
  @override
  @JsonKey()
  final int likesCount;
  @override
  @JsonKey()
  final int dislikesCount;
  @override
  @JsonKey()
  final bool userLiked;
  @override
  @JsonKey()
  final bool userDisliked;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;

  @override
  String toString() {
    return 'FeedComment(id: $id, commentId: $commentId, postId: $postId, authorId: $authorId, content: $content, replyToId: $replyToId, likesCount: $likesCount, dislikesCount: $dislikesCount, userLiked: $userLiked, userDisliked: $userDisliked, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$FeedCommentImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.commentId, commentId) ||
                other.commentId == commentId) &&
            (identical(other.postId, postId) || other.postId == postId) &&
            (identical(other.authorId, authorId) ||
                other.authorId == authorId) &&
            (identical(other.content, content) || other.content == content) &&
            (identical(other.replyToId, replyToId) ||
                other.replyToId == replyToId) &&
            (identical(other.likesCount, likesCount) ||
                other.likesCount == likesCount) &&
            (identical(other.dislikesCount, dislikesCount) ||
                other.dislikesCount == dislikesCount) &&
            (identical(other.userLiked, userLiked) ||
                other.userLiked == userLiked) &&
            (identical(other.userDisliked, userDisliked) ||
                other.userDisliked == userDisliked) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      commentId,
      postId,
      authorId,
      content,
      replyToId,
      likesCount,
      dislikesCount,
      userLiked,
      userDisliked,
      createdAt,
      updatedAt);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$FeedCommentImplCopyWith<_$FeedCommentImpl> get copyWith =>
      __$$FeedCommentImplCopyWithImpl<_$FeedCommentImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$FeedCommentImplToJson(
      this,
    );
  }
}

abstract class _FeedComment implements FeedComment {
  const factory _FeedComment(
      {required final int id,
      required final String commentId,
      required final int postId,
      required final int authorId,
      required final String content,
      final String? replyToId,
      final int likesCount,
      final int dislikesCount,
      final bool userLiked,
      final bool userDisliked,
      required final DateTime createdAt,
      required final DateTime updatedAt}) = _$FeedCommentImpl;

  factory _FeedComment.fromJson(Map<String, dynamic> json) =
      _$FeedCommentImpl.fromJson;

  @override
  int get id;
  @override
  String get commentId;
  @override
  int get postId;
  @override
  int get authorId;
  @override
  String get content;
  @override
  String? get replyToId;
  @override
  int get likesCount;
  @override
  int get dislikesCount;
  @override
  bool get userLiked;
  @override
  bool get userDisliked;
  @override
  DateTime get createdAt;
  @override
  DateTime get updatedAt;
  @override
  @JsonKey(ignore: true)
  _$$FeedCommentImplCopyWith<_$FeedCommentImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
