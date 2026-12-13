// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_auth_outcome.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountAuthOutcome {

/// The account has no registered profile yet: a nickname must be chosen
/// (`POST /profiles/register`) before entering the game.
 bool get needsNickname;/// The user signed into a different, existing UID while the previous
/// guest had match history and no import decision was taken yet, so the
/// one-time "add guest matches?" prompt must be shown.
 bool get canOfferGuestImport;/// Completed matches the previous guest played (`0` when unknown/none).
 int get guestMatchCount;
/// Create a copy of AccountAuthOutcome
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountAuthOutcomeCopyWith<AccountAuthOutcome> get copyWith => _$AccountAuthOutcomeCopyWithImpl<AccountAuthOutcome>(this as AccountAuthOutcome, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountAuthOutcome;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountAuthOutcome&&(identical(other.needsNickname, _this.needsNickname) || other.needsNickname == _this.needsNickname)&&(identical(other.canOfferGuestImport, _this.canOfferGuestImport) || other.canOfferGuestImport == _this.canOfferGuestImport)&&(identical(other.guestMatchCount, _this.guestMatchCount) || other.guestMatchCount == _this.guestMatchCount));
}


@override
int get hashCode {
  final _this = this as AccountAuthOutcome;
  return Object.hash(runtimeType,_this.needsNickname,_this.canOfferGuestImport,_this.guestMatchCount);
}

@override
String toString() {
  final _this = this as AccountAuthOutcome;
  return 'AccountAuthOutcome(needsNickname: ${_this.needsNickname}, canOfferGuestImport: ${_this.canOfferGuestImport}, guestMatchCount: ${_this.guestMatchCount})';
}


}

/// @nodoc
abstract mixin class $AccountAuthOutcomeCopyWith<$Res>  {
  factory $AccountAuthOutcomeCopyWith(AccountAuthOutcome value, $Res Function(AccountAuthOutcome) _then) = _$AccountAuthOutcomeCopyWithImpl;
@useResult
$Res call({
 bool needsNickname, bool canOfferGuestImport, int guestMatchCount
});




}
/// @nodoc
class _$AccountAuthOutcomeCopyWithImpl<$Res>
    implements $AccountAuthOutcomeCopyWith<$Res> {
  _$AccountAuthOutcomeCopyWithImpl(this._self, this._then);

  final AccountAuthOutcome _self;
  final $Res Function(AccountAuthOutcome) _then;

/// Create a copy of AccountAuthOutcome
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? needsNickname = null,Object? canOfferGuestImport = null,Object? guestMatchCount = null,}) {
  return _then(AccountAuthOutcome(
needsNickname: null == needsNickname ? _self.needsNickname : needsNickname // ignore: cast_nullable_to_non_nullable
as bool,canOfferGuestImport: null == canOfferGuestImport ? _self.canOfferGuestImport : canOfferGuestImport // ignore: cast_nullable_to_non_nullable
as bool,guestMatchCount: null == guestMatchCount ? _self.guestMatchCount : guestMatchCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [AccountAuthOutcome].
extension AccountAuthOutcomePatterns on AccountAuthOutcome {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountAuthOutcome value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountAuthOutcome() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountAuthOutcome value)  $default,){
final _that = this;
switch (_that) {
case _AccountAuthOutcome():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountAuthOutcome value)?  $default,){
final _that = this;
switch (_that) {
case _AccountAuthOutcome() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool needsNickname,  bool canOfferGuestImport,  int guestMatchCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountAuthOutcome() when $default != null:
return $default(_that.needsNickname,_that.canOfferGuestImport,_that.guestMatchCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool needsNickname,  bool canOfferGuestImport,  int guestMatchCount)  $default,) {final _that = this;
switch (_that) {
case _AccountAuthOutcome():
return $default(_that.needsNickname,_that.canOfferGuestImport,_that.guestMatchCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool needsNickname,  bool canOfferGuestImport,  int guestMatchCount)?  $default,) {final _that = this;
switch (_that) {
case _AccountAuthOutcome() when $default != null:
return $default(_that.needsNickname,_that.canOfferGuestImport,_that.guestMatchCount);case _:
  return null;

}
}

}

/// @nodoc


class _AccountAuthOutcome implements AccountAuthOutcome {
  const _AccountAuthOutcome({required this.needsNickname, required this.canOfferGuestImport, this.guestMatchCount = 0});
  

/// The account has no registered profile yet: a nickname must be chosen
/// (`POST /profiles/register`) before entering the game.
@override final  bool needsNickname;
/// The user signed into a different, existing UID while the previous
/// guest had match history and no import decision was taken yet, so the
/// one-time "add guest matches?" prompt must be shown.
@override final  bool canOfferGuestImport;
/// Completed matches the previous guest played (`0` when unknown/none).
@override@JsonKey() final  int guestMatchCount;

/// Create a copy of AccountAuthOutcome
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountAuthOutcomeCopyWith<_AccountAuthOutcome> get copyWith => __$AccountAuthOutcomeCopyWithImpl<_AccountAuthOutcome>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountAuthOutcome&&(identical(other.needsNickname, needsNickname) || other.needsNickname == needsNickname)&&(identical(other.canOfferGuestImport, canOfferGuestImport) || other.canOfferGuestImport == canOfferGuestImport)&&(identical(other.guestMatchCount, guestMatchCount) || other.guestMatchCount == guestMatchCount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,needsNickname,canOfferGuestImport,guestMatchCount);
}

@override
String toString() {
    return 'AccountAuthOutcome(needsNickname: $needsNickname, canOfferGuestImport: $canOfferGuestImport, guestMatchCount: $guestMatchCount)';
}


}

/// @nodoc
abstract mixin class _$AccountAuthOutcomeCopyWith<$Res> implements $AccountAuthOutcomeCopyWith<$Res> {
  factory _$AccountAuthOutcomeCopyWith(_AccountAuthOutcome value, $Res Function(_AccountAuthOutcome) _then) = __$AccountAuthOutcomeCopyWithImpl;
@override @useResult
$Res call({
 bool needsNickname, bool canOfferGuestImport, int guestMatchCount
});




}
/// @nodoc
class __$AccountAuthOutcomeCopyWithImpl<$Res>
    implements _$AccountAuthOutcomeCopyWith<$Res> {
  __$AccountAuthOutcomeCopyWithImpl(this._self, this._then);

  final _AccountAuthOutcome _self;
  final $Res Function(_AccountAuthOutcome) _then;

/// Create a copy of AccountAuthOutcome
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? needsNickname = null,Object? canOfferGuestImport = null,Object? guestMatchCount = null,}) {
  return _then(_AccountAuthOutcome(
needsNickname: null == needsNickname ? _self.needsNickname : needsNickname // ignore: cast_nullable_to_non_nullable
as bool,canOfferGuestImport: null == canOfferGuestImport ? _self.canOfferGuestImport : canOfferGuestImport // ignore: cast_nullable_to_non_nullable
as bool,guestMatchCount: null == guestMatchCount ? _self.guestMatchCount : guestMatchCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
