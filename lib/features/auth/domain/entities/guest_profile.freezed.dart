// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'guest_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GuestProfile {

 String get userId; String get guestCode; String get displayName; DateTime get createdAt; AccountType get accountType;
/// Create a copy of GuestProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GuestProfileCopyWith<GuestProfile> get copyWith => _$GuestProfileCopyWithImpl<GuestProfile>(this as GuestProfile, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GuestProfile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GuestProfile&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.guestCode, _this.guestCode) || other.guestCode == _this.guestCode)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.accountType, _this.accountType) || other.accountType == _this.accountType));
}


@override
int get hashCode {
  final _this = this as GuestProfile;
  return Object.hash(runtimeType,_this.userId,_this.guestCode,_this.displayName,_this.createdAt,_this.accountType);
}

@override
String toString() {
  final _this = this as GuestProfile;
  return 'GuestProfile(userId: ${_this.userId}, guestCode: ${_this.guestCode}, displayName: ${_this.displayName}, createdAt: ${_this.createdAt}, accountType: ${_this.accountType})';
}


}

/// @nodoc
abstract mixin class $GuestProfileCopyWith<$Res>  {
  factory $GuestProfileCopyWith(GuestProfile value, $Res Function(GuestProfile) _then) = _$GuestProfileCopyWithImpl;
@useResult
$Res call({
 String userId, String guestCode, String displayName, DateTime createdAt, AccountType accountType
});




}
/// @nodoc
class _$GuestProfileCopyWithImpl<$Res>
    implements $GuestProfileCopyWith<$Res> {
  _$GuestProfileCopyWithImpl(this._self, this._then);

  final GuestProfile _self;
  final $Res Function(GuestProfile) _then;

/// Create a copy of GuestProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? guestCode = null,Object? displayName = null,Object? createdAt = null,Object? accountType = null,}) {
  return _then(GuestProfile(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,guestCode: null == guestCode ? _self.guestCode : guestCode // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,accountType: null == accountType ? _self.accountType : accountType // ignore: cast_nullable_to_non_nullable
as AccountType,
  ));
}

}


/// Adds pattern-matching-related methods to [GuestProfile].
extension GuestProfilePatterns on GuestProfile {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GuestProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GuestProfile() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GuestProfile value)  $default,){
final _that = this;
switch (_that) {
case _GuestProfile():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GuestProfile value)?  $default,){
final _that = this;
switch (_that) {
case _GuestProfile() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId,  String guestCode,  String displayName,  DateTime createdAt,  AccountType accountType)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GuestProfile() when $default != null:
return $default(_that.userId,_that.guestCode,_that.displayName,_that.createdAt,_that.accountType);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId,  String guestCode,  String displayName,  DateTime createdAt,  AccountType accountType)  $default,) {final _that = this;
switch (_that) {
case _GuestProfile():
return $default(_that.userId,_that.guestCode,_that.displayName,_that.createdAt,_that.accountType);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId,  String guestCode,  String displayName,  DateTime createdAt,  AccountType accountType)?  $default,) {final _that = this;
switch (_that) {
case _GuestProfile() when $default != null:
return $default(_that.userId,_that.guestCode,_that.displayName,_that.createdAt,_that.accountType);case _:
  return null;

}
}

}

/// @nodoc


class _GuestProfile extends GuestProfile {
  const _GuestProfile({required this.userId, required this.guestCode, required this.displayName, required this.createdAt, this.accountType = AccountType.guest}): super._();
  

@override final  String userId;
@override final  String guestCode;
@override final  String displayName;
@override final  DateTime createdAt;
@override@JsonKey() final  AccountType accountType;

/// Create a copy of GuestProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GuestProfileCopyWith<_GuestProfile> get copyWith => __$GuestProfileCopyWithImpl<_GuestProfile>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GuestProfile&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.guestCode, guestCode) || other.guestCode == guestCode)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.accountType, accountType) || other.accountType == accountType));
}


@override
int get hashCode {
    return Object.hash(runtimeType,userId,guestCode,displayName,createdAt,accountType);
}

@override
String toString() {
    return 'GuestProfile(userId: $userId, guestCode: $guestCode, displayName: $displayName, createdAt: $createdAt, accountType: $accountType)';
}


}

/// @nodoc
abstract mixin class _$GuestProfileCopyWith<$Res> implements $GuestProfileCopyWith<$Res> {
  factory _$GuestProfileCopyWith(_GuestProfile value, $Res Function(_GuestProfile) _then) = __$GuestProfileCopyWithImpl;
@override @useResult
$Res call({
 String userId, String guestCode, String displayName, DateTime createdAt, AccountType accountType
});




}
/// @nodoc
class __$GuestProfileCopyWithImpl<$Res>
    implements _$GuestProfileCopyWith<$Res> {
  __$GuestProfileCopyWithImpl(this._self, this._then);

  final _GuestProfile _self;
  final $Res Function(_GuestProfile) _then;

/// Create a copy of GuestProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? guestCode = null,Object? displayName = null,Object? createdAt = null,Object? accountType = null,}) {
  return _then(_GuestProfile(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,guestCode: null == guestCode ? _self.guestCode : guestCode // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,accountType: null == accountType ? _self.accountType : accountType // ignore: cast_nullable_to_non_nullable
as AccountType,
  ));
}


}

// dart format on
