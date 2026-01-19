// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

User _$UserFromJson(Map<String, dynamic> json) {
  return _User.fromJson(json);
}

/// @nodoc
mixin _$User {
  int get id => throw _privateConstructorUsedError;
  String get uniqueId => throw _privateConstructorUsedError;
  String get username => throw _privateConstructorUsedError;
  String? get displayName => throw _privateConstructorUsedError;
  String? get avatar => throw _privateConstructorUsedError;
  String? get bio => throw _privateConstructorUsedError;
  String? get region => throw _privateConstructorUsedError;
  String? get publicE2EKey => throw _privateConstructorUsedError;
  DateTime? get lastSeen => throw _privateConstructorUsedError;
  bool get isOnline => throw _privateConstructorUsedError;
  bool get isVerified => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $UserCopyWith<User> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserCopyWith<$Res> {
  factory $UserCopyWith(User value, $Res Function(User) then) =
      _$UserCopyWithImpl<$Res, User>;
  @useResult
  $Res call(
      {int id,
      String uniqueId,
      String username,
      String? displayName,
      String? avatar,
      String? bio,
      String? region,
      String? publicE2EKey,
      DateTime? lastSeen,
      bool isOnline,
      bool isVerified,
      DateTime? createdAt});
}

/// @nodoc
class _$UserCopyWithImpl<$Res, $Val extends User>
    implements $UserCopyWith<$Res> {
  _$UserCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? uniqueId = null,
    Object? username = null,
    Object? displayName = freezed,
    Object? avatar = freezed,
    Object? bio = freezed,
    Object? region = freezed,
    Object? publicE2EKey = freezed,
    Object? lastSeen = freezed,
    Object? isOnline = null,
    Object? isVerified = null,
    Object? createdAt = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      uniqueId: null == uniqueId
          ? _value.uniqueId
          : uniqueId // ignore: cast_nullable_to_non_nullable
              as String,
      username: null == username
          ? _value.username
          : username // ignore: cast_nullable_to_non_nullable
              as String,
      displayName: freezed == displayName
          ? _value.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String?,
      avatar: freezed == avatar
          ? _value.avatar
          : avatar // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      region: freezed == region
          ? _value.region
          : region // ignore: cast_nullable_to_non_nullable
              as String?,
      publicE2EKey: freezed == publicE2EKey
          ? _value.publicE2EKey
          : publicE2EKey // ignore: cast_nullable_to_non_nullable
              as String?,
      lastSeen: freezed == lastSeen
          ? _value.lastSeen
          : lastSeen // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      isOnline: null == isOnline
          ? _value.isOnline
          : isOnline // ignore: cast_nullable_to_non_nullable
              as bool,
      isVerified: null == isVerified
          ? _value.isVerified
          : isVerified // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$UserImplCopyWith<$Res> implements $UserCopyWith<$Res> {
  factory _$$UserImplCopyWith(
          _$UserImpl value, $Res Function(_$UserImpl) then) =
      __$$UserImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int id,
      String uniqueId,
      String username,
      String? displayName,
      String? avatar,
      String? bio,
      String? region,
      String? publicE2EKey,
      DateTime? lastSeen,
      bool isOnline,
      bool isVerified,
      DateTime? createdAt});
}

/// @nodoc
class __$$UserImplCopyWithImpl<$Res>
    extends _$UserCopyWithImpl<$Res, _$UserImpl>
    implements _$$UserImplCopyWith<$Res> {
  __$$UserImplCopyWithImpl(_$UserImpl _value, $Res Function(_$UserImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? uniqueId = null,
    Object? username = null,
    Object? displayName = freezed,
    Object? avatar = freezed,
    Object? bio = freezed,
    Object? region = freezed,
    Object? publicE2EKey = freezed,
    Object? lastSeen = freezed,
    Object? isOnline = null,
    Object? isVerified = null,
    Object? createdAt = freezed,
  }) {
    return _then(_$UserImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      uniqueId: null == uniqueId
          ? _value.uniqueId
          : uniqueId // ignore: cast_nullable_to_non_nullable
              as String,
      username: null == username
          ? _value.username
          : username // ignore: cast_nullable_to_non_nullable
              as String,
      displayName: freezed == displayName
          ? _value.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String?,
      avatar: freezed == avatar
          ? _value.avatar
          : avatar // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      region: freezed == region
          ? _value.region
          : region // ignore: cast_nullable_to_non_nullable
              as String?,
      publicE2EKey: freezed == publicE2EKey
          ? _value.publicE2EKey
          : publicE2EKey // ignore: cast_nullable_to_non_nullable
              as String?,
      lastSeen: freezed == lastSeen
          ? _value.lastSeen
          : lastSeen // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      isOnline: null == isOnline
          ? _value.isOnline
          : isOnline // ignore: cast_nullable_to_non_nullable
              as bool,
      isVerified: null == isVerified
          ? _value.isVerified
          : isVerified // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$UserImpl implements _User {
  const _$UserImpl(
      {required this.id,
      required this.uniqueId,
      required this.username,
      this.displayName,
      this.avatar,
      this.bio,
      this.region,
      this.publicE2EKey,
      this.lastSeen,
      this.isOnline = false,
      this.isVerified = false,
      this.createdAt});

  factory _$UserImpl.fromJson(Map<String, dynamic> json) =>
      _$$UserImplFromJson(json);

  @override
  final int id;
  @override
  final String uniqueId;
  @override
  final String username;
  @override
  final String? displayName;
  @override
  final String? avatar;
  @override
  final String? bio;
  @override
  final String? region;
  @override
  final String? publicE2EKey;
  @override
  final DateTime? lastSeen;
  @override
  @JsonKey()
  final bool isOnline;
  @override
  @JsonKey()
  final bool isVerified;
  @override
  final DateTime? createdAt;

  @override
  String toString() {
    return 'User(id: $id, uniqueId: $uniqueId, username: $username, displayName: $displayName, avatar: $avatar, bio: $bio, region: $region, publicE2EKey: $publicE2EKey, lastSeen: $lastSeen, isOnline: $isOnline, isVerified: $isVerified, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.uniqueId, uniqueId) ||
                other.uniqueId == uniqueId) &&
            (identical(other.username, username) ||
                other.username == username) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.avatar, avatar) || other.avatar == avatar) &&
            (identical(other.bio, bio) || other.bio == bio) &&
            (identical(other.region, region) || other.region == region) &&
            (identical(other.publicE2EKey, publicE2EKey) ||
                other.publicE2EKey == publicE2EKey) &&
            (identical(other.lastSeen, lastSeen) ||
                other.lastSeen == lastSeen) &&
            (identical(other.isOnline, isOnline) ||
                other.isOnline == isOnline) &&
            (identical(other.isVerified, isVerified) ||
                other.isVerified == isVerified) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      uniqueId,
      username,
      displayName,
      avatar,
      bio,
      region,
      publicE2EKey,
      lastSeen,
      isOnline,
      isVerified,
      createdAt);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$UserImplCopyWith<_$UserImpl> get copyWith =>
      __$$UserImplCopyWithImpl<_$UserImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$UserImplToJson(
      this,
    );
  }
}

abstract class _User implements User {
  const factory _User(
      {required final int id,
      required final String uniqueId,
      required final String username,
      final String? displayName,
      final String? avatar,
      final String? bio,
      final String? region,
      final String? publicE2EKey,
      final DateTime? lastSeen,
      final bool isOnline,
      final bool isVerified,
      final DateTime? createdAt}) = _$UserImpl;

  factory _User.fromJson(Map<String, dynamic> json) = _$UserImpl.fromJson;

  @override
  int get id;
  @override
  String get uniqueId;
  @override
  String get username;
  @override
  String? get displayName;
  @override
  String? get avatar;
  @override
  String? get bio;
  @override
  String? get region;
  @override
  String? get publicE2EKey;
  @override
  DateTime? get lastSeen;
  @override
  bool get isOnline;
  @override
  bool get isVerified;
  @override
  DateTime? get createdAt;
  @override
  @JsonKey(ignore: true)
  _$$UserImplCopyWith<_$UserImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$UserProfile {
  int get id => throw _privateConstructorUsedError;
  String get uniqueId => throw _privateConstructorUsedError;
  String get username => throw _privateConstructorUsedError;
  String? get displayName => throw _privateConstructorUsedError;
  String? get avatar => throw _privateConstructorUsedError;
  String? get bio => throw _privateConstructorUsedError;
  String? get region => throw _privateConstructorUsedError;
  String? get publicE2EKey => throw _privateConstructorUsedError;
  DateTime? get lastSeen => throw _privateConstructorUsedError;
  bool get isOnline => throw _privateConstructorUsedError;
  bool get isVerified => throw _privateConstructorUsedError;
  DateTime? get createdAt =>
      throw _privateConstructorUsedError; // Дополнительные поля профиля
  int? get contactsCount => throw _privateConstructorUsedError;
  int? get chatsCount => throw _privateConstructorUsedError;
  bool? get isContact => throw _privateConstructorUsedError;
  String? get subscriptionStatus => throw _privateConstructorUsedError;

  @JsonKey(ignore: true)
  $UserProfileCopyWith<UserProfile> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserProfileCopyWith<$Res> {
  factory $UserProfileCopyWith(
          UserProfile value, $Res Function(UserProfile) then) =
      _$UserProfileCopyWithImpl<$Res, UserProfile>;
  @useResult
  $Res call(
      {int id,
      String uniqueId,
      String username,
      String? displayName,
      String? avatar,
      String? bio,
      String? region,
      String? publicE2EKey,
      DateTime? lastSeen,
      bool isOnline,
      bool isVerified,
      DateTime? createdAt,
      int? contactsCount,
      int? chatsCount,
      bool? isContact,
      String? subscriptionStatus});
}

/// @nodoc
class _$UserProfileCopyWithImpl<$Res, $Val extends UserProfile>
    implements $UserProfileCopyWith<$Res> {
  _$UserProfileCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? uniqueId = null,
    Object? username = null,
    Object? displayName = freezed,
    Object? avatar = freezed,
    Object? bio = freezed,
    Object? region = freezed,
    Object? publicE2EKey = freezed,
    Object? lastSeen = freezed,
    Object? isOnline = null,
    Object? isVerified = null,
    Object? createdAt = freezed,
    Object? contactsCount = freezed,
    Object? chatsCount = freezed,
    Object? isContact = freezed,
    Object? subscriptionStatus = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      uniqueId: null == uniqueId
          ? _value.uniqueId
          : uniqueId // ignore: cast_nullable_to_non_nullable
              as String,
      username: null == username
          ? _value.username
          : username // ignore: cast_nullable_to_non_nullable
              as String,
      displayName: freezed == displayName
          ? _value.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String?,
      avatar: freezed == avatar
          ? _value.avatar
          : avatar // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      region: freezed == region
          ? _value.region
          : region // ignore: cast_nullable_to_non_nullable
              as String?,
      publicE2EKey: freezed == publicE2EKey
          ? _value.publicE2EKey
          : publicE2EKey // ignore: cast_nullable_to_non_nullable
              as String?,
      lastSeen: freezed == lastSeen
          ? _value.lastSeen
          : lastSeen // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      isOnline: null == isOnline
          ? _value.isOnline
          : isOnline // ignore: cast_nullable_to_non_nullable
              as bool,
      isVerified: null == isVerified
          ? _value.isVerified
          : isVerified // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      contactsCount: freezed == contactsCount
          ? _value.contactsCount
          : contactsCount // ignore: cast_nullable_to_non_nullable
              as int?,
      chatsCount: freezed == chatsCount
          ? _value.chatsCount
          : chatsCount // ignore: cast_nullable_to_non_nullable
              as int?,
      isContact: freezed == isContact
          ? _value.isContact
          : isContact // ignore: cast_nullable_to_non_nullable
              as bool?,
      subscriptionStatus: freezed == subscriptionStatus
          ? _value.subscriptionStatus
          : subscriptionStatus // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$UserProfileImplCopyWith<$Res>
    implements $UserProfileCopyWith<$Res> {
  factory _$$UserProfileImplCopyWith(
          _$UserProfileImpl value, $Res Function(_$UserProfileImpl) then) =
      __$$UserProfileImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int id,
      String uniqueId,
      String username,
      String? displayName,
      String? avatar,
      String? bio,
      String? region,
      String? publicE2EKey,
      DateTime? lastSeen,
      bool isOnline,
      bool isVerified,
      DateTime? createdAt,
      int? contactsCount,
      int? chatsCount,
      bool? isContact,
      String? subscriptionStatus});
}

/// @nodoc
class __$$UserProfileImplCopyWithImpl<$Res>
    extends _$UserProfileCopyWithImpl<$Res, _$UserProfileImpl>
    implements _$$UserProfileImplCopyWith<$Res> {
  __$$UserProfileImplCopyWithImpl(
      _$UserProfileImpl _value, $Res Function(_$UserProfileImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? uniqueId = null,
    Object? username = null,
    Object? displayName = freezed,
    Object? avatar = freezed,
    Object? bio = freezed,
    Object? region = freezed,
    Object? publicE2EKey = freezed,
    Object? lastSeen = freezed,
    Object? isOnline = null,
    Object? isVerified = null,
    Object? createdAt = freezed,
    Object? contactsCount = freezed,
    Object? chatsCount = freezed,
    Object? isContact = freezed,
    Object? subscriptionStatus = freezed,
  }) {
    return _then(_$UserProfileImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int,
      uniqueId: null == uniqueId
          ? _value.uniqueId
          : uniqueId // ignore: cast_nullable_to_non_nullable
              as String,
      username: null == username
          ? _value.username
          : username // ignore: cast_nullable_to_non_nullable
              as String,
      displayName: freezed == displayName
          ? _value.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String?,
      avatar: freezed == avatar
          ? _value.avatar
          : avatar // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      region: freezed == region
          ? _value.region
          : region // ignore: cast_nullable_to_non_nullable
              as String?,
      publicE2EKey: freezed == publicE2EKey
          ? _value.publicE2EKey
          : publicE2EKey // ignore: cast_nullable_to_non_nullable
              as String?,
      lastSeen: freezed == lastSeen
          ? _value.lastSeen
          : lastSeen // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      isOnline: null == isOnline
          ? _value.isOnline
          : isOnline // ignore: cast_nullable_to_non_nullable
              as bool,
      isVerified: null == isVerified
          ? _value.isVerified
          : isVerified // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      contactsCount: freezed == contactsCount
          ? _value.contactsCount
          : contactsCount // ignore: cast_nullable_to_non_nullable
              as int?,
      chatsCount: freezed == chatsCount
          ? _value.chatsCount
          : chatsCount // ignore: cast_nullable_to_non_nullable
              as int?,
      isContact: freezed == isContact
          ? _value.isContact
          : isContact // ignore: cast_nullable_to_non_nullable
              as bool?,
      subscriptionStatus: freezed == subscriptionStatus
          ? _value.subscriptionStatus
          : subscriptionStatus // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc

class _$UserProfileImpl implements _UserProfile {
  const _$UserProfileImpl(
      {required this.id,
      required this.uniqueId,
      required this.username,
      this.displayName,
      this.avatar,
      this.bio,
      this.region,
      this.publicE2EKey,
      this.lastSeen,
      this.isOnline = false,
      this.isVerified = false,
      this.createdAt,
      this.contactsCount,
      this.chatsCount,
      this.isContact,
      this.subscriptionStatus});

  @override
  final int id;
  @override
  final String uniqueId;
  @override
  final String username;
  @override
  final String? displayName;
  @override
  final String? avatar;
  @override
  final String? bio;
  @override
  final String? region;
  @override
  final String? publicE2EKey;
  @override
  final DateTime? lastSeen;
  @override
  @JsonKey()
  final bool isOnline;
  @override
  @JsonKey()
  final bool isVerified;
  @override
  final DateTime? createdAt;
// Дополнительные поля профиля
  @override
  final int? contactsCount;
  @override
  final int? chatsCount;
  @override
  final bool? isContact;
  @override
  final String? subscriptionStatus;

  @override
  String toString() {
    return 'UserProfile(id: $id, uniqueId: $uniqueId, username: $username, displayName: $displayName, avatar: $avatar, bio: $bio, region: $region, publicE2EKey: $publicE2EKey, lastSeen: $lastSeen, isOnline: $isOnline, isVerified: $isVerified, createdAt: $createdAt, contactsCount: $contactsCount, chatsCount: $chatsCount, isContact: $isContact, subscriptionStatus: $subscriptionStatus)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserProfileImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.uniqueId, uniqueId) ||
                other.uniqueId == uniqueId) &&
            (identical(other.username, username) ||
                other.username == username) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.avatar, avatar) || other.avatar == avatar) &&
            (identical(other.bio, bio) || other.bio == bio) &&
            (identical(other.region, region) || other.region == region) &&
            (identical(other.publicE2EKey, publicE2EKey) ||
                other.publicE2EKey == publicE2EKey) &&
            (identical(other.lastSeen, lastSeen) ||
                other.lastSeen == lastSeen) &&
            (identical(other.isOnline, isOnline) ||
                other.isOnline == isOnline) &&
            (identical(other.isVerified, isVerified) ||
                other.isVerified == isVerified) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.contactsCount, contactsCount) ||
                other.contactsCount == contactsCount) &&
            (identical(other.chatsCount, chatsCount) ||
                other.chatsCount == chatsCount) &&
            (identical(other.isContact, isContact) ||
                other.isContact == isContact) &&
            (identical(other.subscriptionStatus, subscriptionStatus) ||
                other.subscriptionStatus == subscriptionStatus));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      uniqueId,
      username,
      displayName,
      avatar,
      bio,
      region,
      publicE2EKey,
      lastSeen,
      isOnline,
      isVerified,
      createdAt,
      contactsCount,
      chatsCount,
      isContact,
      subscriptionStatus);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$UserProfileImplCopyWith<_$UserProfileImpl> get copyWith =>
      __$$UserProfileImplCopyWithImpl<_$UserProfileImpl>(this, _$identity);
}

abstract class _UserProfile implements UserProfile {
  const factory _UserProfile(
      {required final int id,
      required final String uniqueId,
      required final String username,
      final String? displayName,
      final String? avatar,
      final String? bio,
      final String? region,
      final String? publicE2EKey,
      final DateTime? lastSeen,
      final bool isOnline,
      final bool isVerified,
      final DateTime? createdAt,
      final int? contactsCount,
      final int? chatsCount,
      final bool? isContact,
      final String? subscriptionStatus}) = _$UserProfileImpl;

  @override
  int get id;
  @override
  String get uniqueId;
  @override
  String get username;
  @override
  String? get displayName;
  @override
  String? get avatar;
  @override
  String? get bio;
  @override
  String? get region;
  @override
  String? get publicE2EKey;
  @override
  DateTime? get lastSeen;
  @override
  bool get isOnline;
  @override
  bool get isVerified;
  @override
  DateTime? get createdAt;
  @override // Дополнительные поля профиля
  int? get contactsCount;
  @override
  int? get chatsCount;
  @override
  bool? get isContact;
  @override
  String? get subscriptionStatus;
  @override
  @JsonKey(ignore: true)
  _$$UserProfileImplCopyWith<_$UserProfileImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

UserStatus _$UserStatusFromJson(Map<String, dynamic> json) {
  return _UserStatus.fromJson(json);
}

/// @nodoc
mixin _$UserStatus {
  String get userId => throw _privateConstructorUsedError;
  bool get isOnline => throw _privateConstructorUsedError;
  DateTime? get lastSeen => throw _privateConstructorUsedError;
  String? get customStatus => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $UserStatusCopyWith<UserStatus> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserStatusCopyWith<$Res> {
  factory $UserStatusCopyWith(
          UserStatus value, $Res Function(UserStatus) then) =
      _$UserStatusCopyWithImpl<$Res, UserStatus>;
  @useResult
  $Res call(
      {String userId, bool isOnline, DateTime? lastSeen, String? customStatus});
}

/// @nodoc
class _$UserStatusCopyWithImpl<$Res, $Val extends UserStatus>
    implements $UserStatusCopyWith<$Res> {
  _$UserStatusCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? isOnline = null,
    Object? lastSeen = freezed,
    Object? customStatus = freezed,
  }) {
    return _then(_value.copyWith(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      isOnline: null == isOnline
          ? _value.isOnline
          : isOnline // ignore: cast_nullable_to_non_nullable
              as bool,
      lastSeen: freezed == lastSeen
          ? _value.lastSeen
          : lastSeen // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      customStatus: freezed == customStatus
          ? _value.customStatus
          : customStatus // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$UserStatusImplCopyWith<$Res>
    implements $UserStatusCopyWith<$Res> {
  factory _$$UserStatusImplCopyWith(
          _$UserStatusImpl value, $Res Function(_$UserStatusImpl) then) =
      __$$UserStatusImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String userId, bool isOnline, DateTime? lastSeen, String? customStatus});
}

/// @nodoc
class __$$UserStatusImplCopyWithImpl<$Res>
    extends _$UserStatusCopyWithImpl<$Res, _$UserStatusImpl>
    implements _$$UserStatusImplCopyWith<$Res> {
  __$$UserStatusImplCopyWithImpl(
      _$UserStatusImpl _value, $Res Function(_$UserStatusImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? isOnline = null,
    Object? lastSeen = freezed,
    Object? customStatus = freezed,
  }) {
    return _then(_$UserStatusImpl(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      isOnline: null == isOnline
          ? _value.isOnline
          : isOnline // ignore: cast_nullable_to_non_nullable
              as bool,
      lastSeen: freezed == lastSeen
          ? _value.lastSeen
          : lastSeen // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      customStatus: freezed == customStatus
          ? _value.customStatus
          : customStatus // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$UserStatusImpl implements _UserStatus {
  const _$UserStatusImpl(
      {required this.userId,
      required this.isOnline,
      this.lastSeen,
      this.customStatus});

  factory _$UserStatusImpl.fromJson(Map<String, dynamic> json) =>
      _$$UserStatusImplFromJson(json);

  @override
  final String userId;
  @override
  final bool isOnline;
  @override
  final DateTime? lastSeen;
  @override
  final String? customStatus;

  @override
  String toString() {
    return 'UserStatus(userId: $userId, isOnline: $isOnline, lastSeen: $lastSeen, customStatus: $customStatus)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserStatusImpl &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.isOnline, isOnline) ||
                other.isOnline == isOnline) &&
            (identical(other.lastSeen, lastSeen) ||
                other.lastSeen == lastSeen) &&
            (identical(other.customStatus, customStatus) ||
                other.customStatus == customStatus));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode =>
      Object.hash(runtimeType, userId, isOnline, lastSeen, customStatus);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$UserStatusImplCopyWith<_$UserStatusImpl> get copyWith =>
      __$$UserStatusImplCopyWithImpl<_$UserStatusImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$UserStatusImplToJson(
      this,
    );
  }
}

abstract class _UserStatus implements UserStatus {
  const factory _UserStatus(
      {required final String userId,
      required final bool isOnline,
      final DateTime? lastSeen,
      final String? customStatus}) = _$UserStatusImpl;

  factory _UserStatus.fromJson(Map<String, dynamic> json) =
      _$UserStatusImpl.fromJson;

  @override
  String get userId;
  @override
  bool get isOnline;
  @override
  DateTime? get lastSeen;
  @override
  String? get customStatus;
  @override
  @JsonKey(ignore: true)
  _$$UserStatusImplCopyWith<_$UserStatusImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
