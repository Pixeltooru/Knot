// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'feed_post.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

AuthorInfo _$AuthorInfoFromJson(Map<String, dynamic> json) {
  return _AuthorInfo.fromJson(json);
}

/// @nodoc
mixin _$AuthorInfo {
  int get userId => throw _privateConstructorUsedError;
  String? get username => throw _privateConstructorUsedError;
  String? get avatarUrl => throw _privateConstructorUsedError;
  String? get avatarId => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $AuthorInfoCopyWith<AuthorInfo> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AuthorInfoCopyWith<$Res> {
  factory $AuthorInfoCopyWith(
          AuthorInfo value, $Res Function(AuthorInfo) then) =
      _$AuthorInfoCopyWithImpl<$Res, AuthorInfo>;
  @useResult
  $Res call(
      {int userId, String? username, String? avatarUrl, String? avatarId});
}

/// @nodoc
class _$AuthorInfoCopyWithImpl<$Res, $Val extends AuthorInfo>
    implements $AuthorInfoCopyWith<$Res> {
  _$AuthorInfoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? username = freezed,
    Object? avatarUrl = freezed,
    Object? avatarId = freezed,
  }) {
    return _then(_value.copyWith(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as int,
      username: freezed == username
          ? _value.username
          : username // ignore: cast_nullable_to_non_nullable
              as String?,
      avatarUrl: freezed == avatarUrl
          ? _value.avatarUrl
          : avatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      avatarId: freezed == avatarId
          ? _value.avatarId
          : avatarId // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$AuthorInfoImplCopyWith<$Res>
    implements $AuthorInfoCopyWith<$Res> {
  factory _$$AuthorInfoImplCopyWith(
          _$AuthorInfoImpl value, $Res Function(_$AuthorInfoImpl) then) =
      __$$AuthorInfoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int userId, String? username, String? avatarUrl, String? avatarId});
}

/// @nodoc
class __$$AuthorInfoImplCopyWithImpl<$Res>
    extends _$AuthorInfoCopyWithImpl<$Res, _$AuthorInfoImpl>
    implements _$$AuthorInfoImplCopyWith<$Res> {
  __$$AuthorInfoImplCopyWithImpl(
      _$AuthorInfoImpl _value, $Res Function(_$AuthorInfoImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? username = freezed,
    Object? avatarUrl = freezed,
    Object? avatarId = freezed,
  }) {
    return _then(_$AuthorInfoImpl(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as int,
      username: freezed == username
          ? _value.username
          : username // ignore: cast_nullable_to_non_nullable
              as String?,
      avatarUrl: freezed == avatarUrl
          ? _value.avatarUrl
          : avatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      avatarId: freezed == avatarId
          ? _value.avatarId
          : avatarId // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$AuthorInfoImpl implements _AuthorInfo {
  const _$AuthorInfoImpl(
      {this.userId = 0, this.username, this.avatarUrl, this.avatarId});

  factory _$AuthorInfoImpl.fromJson(Map<String, dynamic> json) =>
      _$$AuthorInfoImplFromJson(json);

  @override
  @JsonKey()
  final int userId;
  @override
  final String? username;
  @override
  final String? avatarUrl;
  @override
  final String? avatarId;

  @override
  String toString() {
    return 'AuthorInfo(userId: $userId, username: $username, avatarUrl: $avatarUrl, avatarId: $avatarId)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$AuthorInfoImpl &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.username, username) ||
                other.username == username) &&
            (identical(other.avatarUrl, avatarUrl) ||
                other.avatarUrl == avatarUrl) &&
            (identical(other.avatarId, avatarId) ||
                other.avatarId == avatarId));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode =>
      Object.hash(runtimeType, userId, username, avatarUrl, avatarId);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$AuthorInfoImplCopyWith<_$AuthorInfoImpl> get copyWith =>
      __$$AuthorInfoImplCopyWithImpl<_$AuthorInfoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$AuthorInfoImplToJson(
      this,
    );
  }
}

abstract class _AuthorInfo implements AuthorInfo {
  const factory _AuthorInfo(
      {final int userId,
      final String? username,
      final String? avatarUrl,
      final String? avatarId}) = _$AuthorInfoImpl;

  factory _AuthorInfo.fromJson(Map<String, dynamic> json) =
      _$AuthorInfoImpl.fromJson;

  @override
  int get userId;
  @override
  String? get username;
  @override
  String? get avatarUrl;
  @override
  String? get avatarId;
  @override
  @JsonKey(ignore: true)
  _$$AuthorInfoImplCopyWith<_$AuthorInfoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

FeedPost _$FeedPostFromJson(Map<String, dynamic> json) {
  return _FeedPost.fromJson(json);
}

/// @nodoc
mixin _$FeedPost {
  int get id => throw _privateConstructorUsedError;
  String? get postId => throw _privateConstructorUsedError;
  int get authorId => throw _privateConstructorUsedError;
  AuthorInfo? get author => throw _privateConstructorUsedError;
  String get content => throw _privateConstructorUsedError;
  List<String> get mediaIds => throw _privateConstructorUsedError;
  int get viewsCount => throw _privateConstructorUsedError;
  int get likesCount => throw _privateConstructorUsedError;
  int get dislikesCount => throw _privateConstructorUsedError;
  int get commentsCount => throw _privateConstructorUsedError;
  int get favoritesCount => throw _privateConstructorUsedError;
  bool get isPinned => throw _privateConstructorUsedError;
  bool get isArchived => throw _privateConstructorUsedError;
  bool get isReported => throw _privateConstructorUsedError;
  bool get userLiked => throw _privateConstructorUsedError;
  bool get userDisliked => throw _privateConstructorUsedError;
  bool get userFavorited => throw _privateConstructorUsedError;
  bool get userHidden => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $FeedPostCopyWith<FeedPost> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $FeedPostCopyWith<$Res> {
  factory $FeedPostCopyWith(FeedPost value, $Res Function(FeedPost) then) =
      _$FeedPostCopyWithImpl<$Res, FeedPost>;
  @useResult
  $Res call(
      {int id,
      String? postId,
      int authorId,
      AuthorInfo? author,
      String content,
      List<String> mediaIds,
      int viewsCount,
      int likesCount,
      int dislikesCount,
      int commentsCount,
      int favoritesCount,
      bool isPinned,
      bool isArchived,
      bool isReported,
      bool userLiked,
      bool userDisliked,
      bool userFavorited,
      bool userHidden,
      DateTime? createdAt,
      DateTime? updatedAt});

  $AuthorInfoCopyWith<$Res>? get author;
}

/// @nodoc
class _$FeedPostCopyWithImpl<$Res, $Val extends FeedPost>
    implements $FeedPostCopyWith<$Res> {
  _$FeedPostCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? postId = freezed,
    Object? authorId = null,
    Object? author = freezed,
    Object? content = null,
    Object? mediaIds = null,
    Object? viewsCount = null,
    Object? likesCount = null,
    Object? dislikesCount = null,
    Object? commentsCount = null,
    Object? favoritesCount = null,
    Object? isPinned = null,
    Object? isArchived = null,
    Object? isReported = null,
    Object? userLiked = null,
    Object? userDisliked = null,
    Object? userFavorited = null,
    Object? userHidden = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      postId: freezed == postId
          ? _value.postId
          : postId // ignore: cast_nullable_to_non_nullable
              as String?,
      authorId: null == authorId
          ? _value.authorId
          : authorId // ignore: cast_nullable_to_non_nullable
              as int,
      author: freezed == author
          ? _value.author
          : author // ignore: cast_nullable_to_non_nullable
              as AuthorInfo?,
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      mediaIds: null == mediaIds
          ? _value.mediaIds
          : mediaIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
      viewsCount: null == viewsCount
          ? _value.viewsCount
          : viewsCount // ignore: cast_nullable_to_non_nullable
              as int,
      likesCount: null == likesCount
          ? _value.likesCount
          : likesCount // ignore: cast_nullable_to_non_nullable
              as int,
      dislikesCount: null == dislikesCount
          ? _value.dislikesCount
          : dislikesCount // ignore: cast_nullable_to_non_nullable
              as int,
      commentsCount: null == commentsCount
          ? _value.commentsCount
          : commentsCount // ignore: cast_nullable_to_non_nullable
              as int,
      favoritesCount: null == favoritesCount
          ? _value.favoritesCount
          : favoritesCount // ignore: cast_nullable_to_non_nullable
              as int,
      isPinned: null == isPinned
          ? _value.isPinned
          : isPinned // ignore: cast_nullable_to_non_nullable
              as bool,
      isArchived: null == isArchived
          ? _value.isArchived
          : isArchived // ignore: cast_nullable_to_non_nullable
              as bool,
      isReported: null == isReported
          ? _value.isReported
          : isReported // ignore: cast_nullable_to_non_nullable
              as bool,
      userLiked: null == userLiked
          ? _value.userLiked
          : userLiked // ignore: cast_nullable_to_non_nullable
              as bool,
      userDisliked: null == userDisliked
          ? _value.userDisliked
          : userDisliked // ignore: cast_nullable_to_non_nullable
              as bool,
      userFavorited: null == userFavorited
          ? _value.userFavorited
          : userFavorited // ignore: cast_nullable_to_non_nullable
              as bool,
      userHidden: null == userHidden
          ? _value.userHidden
          : userHidden // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }

  @override
  @pragma('vm:prefer-inline')
  $AuthorInfoCopyWith<$Res>? get author {
    if (_value.author == null) {
      return null;
    }

    return $AuthorInfoCopyWith<$Res>(_value.author!, (value) {
      return _then(_value.copyWith(author: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$FeedPostImplCopyWith<$Res>
    implements $FeedPostCopyWith<$Res> {
  factory _$$FeedPostImplCopyWith(
          _$FeedPostImpl value, $Res Function(_$FeedPostImpl) then) =
      __$$FeedPostImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int id,
      String? postId,
      int authorId,
      AuthorInfo? author,
      String content,
      List<String> mediaIds,
      int viewsCount,
      int likesCount,
      int dislikesCount,
      int commentsCount,
      int favoritesCount,
      bool isPinned,
      bool isArchived,
      bool isReported,
      bool userLiked,
      bool userDisliked,
      bool userFavorited,
      bool userHidden,
      DateTime? createdAt,
      DateTime? updatedAt});

  @override
  $AuthorInfoCopyWith<$Res>? get author;
}

/// @nodoc
class __$$FeedPostImplCopyWithImpl<$Res>
    extends _$FeedPostCopyWithImpl<$Res, _$FeedPostImpl>
    implements _$$FeedPostImplCopyWith<$Res> {
  __$$FeedPostImplCopyWithImpl(
      _$FeedPostImpl _value, $Res Function(_$FeedPostImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? postId = freezed,
    Object? authorId = null,
    Object? author = freezed,
    Object? content = null,
    Object? mediaIds = null,
    Object? viewsCount = null,
    Object? likesCount = null,
    Object? dislikesCount = null,
    Object? commentsCount = null,
    Object? favoritesCount = null,
    Object? isPinned = null,
    Object? isArchived = null,
    Object? isReported = null,
    Object? userLiked = null,
    Object? userDisliked = null,
    Object? userFavorited = null,
    Object? userHidden = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_$FeedPostImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      postId: freezed == postId
          ? _value.postId
          : postId // ignore: cast_nullable_to_non_nullable
              as String?,
      authorId: null == authorId
          ? _value.authorId
          : authorId // ignore: cast_nullable_to_non_nullable
              as int,
      author: freezed == author
          ? _value.author
          : author // ignore: cast_nullable_to_non_nullable
              as AuthorInfo?,
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      mediaIds: null == mediaIds
          ? _value._mediaIds
          : mediaIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
      viewsCount: null == viewsCount
          ? _value.viewsCount
          : viewsCount // ignore: cast_nullable_to_non_nullable
              as int,
      likesCount: null == likesCount
          ? _value.likesCount
          : likesCount // ignore: cast_nullable_to_non_nullable
              as int,
      dislikesCount: null == dislikesCount
          ? _value.dislikesCount
          : dislikesCount // ignore: cast_nullable_to_non_nullable
              as int,
      commentsCount: null == commentsCount
          ? _value.commentsCount
          : commentsCount // ignore: cast_nullable_to_non_nullable
              as int,
      favoritesCount: null == favoritesCount
          ? _value.favoritesCount
          : favoritesCount // ignore: cast_nullable_to_non_nullable
              as int,
      isPinned: null == isPinned
          ? _value.isPinned
          : isPinned // ignore: cast_nullable_to_non_nullable
              as bool,
      isArchived: null == isArchived
          ? _value.isArchived
          : isArchived // ignore: cast_nullable_to_non_nullable
              as bool,
      isReported: null == isReported
          ? _value.isReported
          : isReported // ignore: cast_nullable_to_non_nullable
              as bool,
      userLiked: null == userLiked
          ? _value.userLiked
          : userLiked // ignore: cast_nullable_to_non_nullable
              as bool,
      userDisliked: null == userDisliked
          ? _value.userDisliked
          : userDisliked // ignore: cast_nullable_to_non_nullable
              as bool,
      userFavorited: null == userFavorited
          ? _value.userFavorited
          : userFavorited // ignore: cast_nullable_to_non_nullable
              as bool,
      userHidden: null == userHidden
          ? _value.userHidden
          : userHidden // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$FeedPostImpl implements _FeedPost {
  const _$FeedPostImpl(
      {this.id = 0,
      this.postId,
      this.authorId = 0,
      this.author,
      required this.content,
      final List<String> mediaIds = const [],
      this.viewsCount = 0,
      this.likesCount = 0,
      this.dislikesCount = 0,
      this.commentsCount = 0,
      this.favoritesCount = 0,
      this.isPinned = false,
      this.isArchived = false,
      this.isReported = false,
      this.userLiked = false,
      this.userDisliked = false,
      this.userFavorited = false,
      this.userHidden = false,
      this.createdAt,
      this.updatedAt})
      : _mediaIds = mediaIds;

  factory _$FeedPostImpl.fromJson(Map<String, dynamic> json) =>
      _$$FeedPostImplFromJson(json);

  @override
  @JsonKey()
  final int id;
  @override
  final String? postId;
  @override
  @JsonKey()
  final int authorId;
  @override
  final AuthorInfo? author;
  @override
  final String content;
  final List<String> _mediaIds;
  @override
  @JsonKey()
  List<String> get mediaIds {
    if (_mediaIds is EqualUnmodifiableListView) return _mediaIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_mediaIds);
  }

  @override
  @JsonKey()
  final int viewsCount;
  @override
  @JsonKey()
  final int likesCount;
  @override
  @JsonKey()
  final int dislikesCount;
  @override
  @JsonKey()
  final int commentsCount;
  @override
  @JsonKey()
  final int favoritesCount;
  @override
  @JsonKey()
  final bool isPinned;
  @override
  @JsonKey()
  final bool isArchived;
  @override
  @JsonKey()
  final bool isReported;
  @override
  @JsonKey()
  final bool userLiked;
  @override
  @JsonKey()
  final bool userDisliked;
  @override
  @JsonKey()
  final bool userFavorited;
  @override
  @JsonKey()
  final bool userHidden;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'FeedPost(id: $id, postId: $postId, authorId: $authorId, author: $author, content: $content, mediaIds: $mediaIds, viewsCount: $viewsCount, likesCount: $likesCount, dislikesCount: $dislikesCount, commentsCount: $commentsCount, favoritesCount: $favoritesCount, isPinned: $isPinned, isArchived: $isArchived, isReported: $isReported, userLiked: $userLiked, userDisliked: $userDisliked, userFavorited: $userFavorited, userHidden: $userHidden, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$FeedPostImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.postId, postId) || other.postId == postId) &&
            (identical(other.authorId, authorId) ||
                other.authorId == authorId) &&
            (identical(other.author, author) || other.author == author) &&
            (identical(other.content, content) || other.content == content) &&
            const DeepCollectionEquality().equals(other._mediaIds, _mediaIds) &&
            (identical(other.viewsCount, viewsCount) ||
                other.viewsCount == viewsCount) &&
            (identical(other.likesCount, likesCount) ||
                other.likesCount == likesCount) &&
            (identical(other.dislikesCount, dislikesCount) ||
                other.dislikesCount == dislikesCount) &&
            (identical(other.commentsCount, commentsCount) ||
                other.commentsCount == commentsCount) &&
            (identical(other.favoritesCount, favoritesCount) ||
                other.favoritesCount == favoritesCount) &&
            (identical(other.isPinned, isPinned) ||
                other.isPinned == isPinned) &&
            (identical(other.isArchived, isArchived) ||
                other.isArchived == isArchived) &&
            (identical(other.isReported, isReported) ||
                other.isReported == isReported) &&
            (identical(other.userLiked, userLiked) ||
                other.userLiked == userLiked) &&
            (identical(other.userDisliked, userDisliked) ||
                other.userDisliked == userDisliked) &&
            (identical(other.userFavorited, userFavorited) ||
                other.userFavorited == userFavorited) &&
            (identical(other.userHidden, userHidden) ||
                other.userHidden == userHidden) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        id,
        postId,
        authorId,
        author,
        content,
        const DeepCollectionEquality().hash(_mediaIds),
        viewsCount,
        likesCount,
        dislikesCount,
        commentsCount,
        favoritesCount,
        isPinned,
        isArchived,
        isReported,
        userLiked,
        userDisliked,
        userFavorited,
        userHidden,
        createdAt,
        updatedAt
      ]);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$FeedPostImplCopyWith<_$FeedPostImpl> get copyWith =>
      __$$FeedPostImplCopyWithImpl<_$FeedPostImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$FeedPostImplToJson(
      this,
    );
  }
}

abstract class _FeedPost implements FeedPost {
  const factory _FeedPost(
      {final int id,
      final String? postId,
      final int authorId,
      final AuthorInfo? author,
      required final String content,
      final List<String> mediaIds,
      final int viewsCount,
      final int likesCount,
      final int dislikesCount,
      final int commentsCount,
      final int favoritesCount,
      final bool isPinned,
      final bool isArchived,
      final bool isReported,
      final bool userLiked,
      final bool userDisliked,
      final bool userFavorited,
      final bool userHidden,
      final DateTime? createdAt,
      final DateTime? updatedAt}) = _$FeedPostImpl;

  factory _FeedPost.fromJson(Map<String, dynamic> json) =
      _$FeedPostImpl.fromJson;

  @override
  int get id;
  @override
  String? get postId;
  @override
  int get authorId;
  @override
  AuthorInfo? get author;
  @override
  String get content;
  @override
  List<String> get mediaIds;
  @override
  int get viewsCount;
  @override
  int get likesCount;
  @override
  int get dislikesCount;
  @override
  int get commentsCount;
  @override
  int get favoritesCount;
  @override
  bool get isPinned;
  @override
  bool get isArchived;
  @override
  bool get isReported;
  @override
  bool get userLiked;
  @override
  bool get userDisliked;
  @override
  bool get userFavorited;
  @override
  bool get userHidden;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;
  @override
  @JsonKey(ignore: true)
  _$$FeedPostImplCopyWith<_$FeedPostImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
