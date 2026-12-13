// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'table_lobby.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SeatedPlayer {

 int get seatIndex; String get userId; String get displayName; bool get isHost; int get tableLosses; bool get isConnected; DateTime get joinedAt;/// Server-driven bot seat (`bot:XXXX` id): never the viewer or the host.
 bool get isBot;
/// Create a copy of SeatedPlayer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeatedPlayerCopyWith<SeatedPlayer> get copyWith => _$SeatedPlayerCopyWithImpl<SeatedPlayer>(this as SeatedPlayer, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SeatedPlayer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeatedPlayer&&(identical(other.seatIndex, _this.seatIndex) || other.seatIndex == _this.seatIndex)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.isHost, _this.isHost) || other.isHost == _this.isHost)&&(identical(other.tableLosses, _this.tableLosses) || other.tableLosses == _this.tableLosses)&&(identical(other.isConnected, _this.isConnected) || other.isConnected == _this.isConnected)&&(identical(other.joinedAt, _this.joinedAt) || other.joinedAt == _this.joinedAt)&&(identical(other.isBot, _this.isBot) || other.isBot == _this.isBot));
}


@override
int get hashCode {
  final _this = this as SeatedPlayer;
  return Object.hash(runtimeType,_this.seatIndex,_this.userId,_this.displayName,_this.isHost,_this.tableLosses,_this.isConnected,_this.joinedAt,_this.isBot);
}

@override
String toString() {
  final _this = this as SeatedPlayer;
  return 'SeatedPlayer(seatIndex: ${_this.seatIndex}, userId: ${_this.userId}, displayName: ${_this.displayName}, isHost: ${_this.isHost}, tableLosses: ${_this.tableLosses}, isConnected: ${_this.isConnected}, joinedAt: ${_this.joinedAt}, isBot: ${_this.isBot})';
}


}

/// @nodoc
abstract mixin class $SeatedPlayerCopyWith<$Res>  {
  factory $SeatedPlayerCopyWith(SeatedPlayer value, $Res Function(SeatedPlayer) _then) = _$SeatedPlayerCopyWithImpl;
@useResult
$Res call({
 int seatIndex, String userId, String displayName, bool isHost, int tableLosses, bool isConnected, DateTime joinedAt, bool isBot
});




}
/// @nodoc
class _$SeatedPlayerCopyWithImpl<$Res>
    implements $SeatedPlayerCopyWith<$Res> {
  _$SeatedPlayerCopyWithImpl(this._self, this._then);

  final SeatedPlayer _self;
  final $Res Function(SeatedPlayer) _then;

/// Create a copy of SeatedPlayer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seatIndex = null,Object? userId = null,Object? displayName = null,Object? isHost = null,Object? tableLosses = null,Object? isConnected = null,Object? joinedAt = null,Object? isBot = null,}) {
  return _then(SeatedPlayer(
seatIndex: null == seatIndex ? _self.seatIndex : seatIndex // ignore: cast_nullable_to_non_nullable
as int,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,isHost: null == isHost ? _self.isHost : isHost // ignore: cast_nullable_to_non_nullable
as bool,tableLosses: null == tableLosses ? _self.tableLosses : tableLosses // ignore: cast_nullable_to_non_nullable
as int,isConnected: null == isConnected ? _self.isConnected : isConnected // ignore: cast_nullable_to_non_nullable
as bool,joinedAt: null == joinedAt ? _self.joinedAt : joinedAt // ignore: cast_nullable_to_non_nullable
as DateTime,isBot: null == isBot ? _self.isBot : isBot // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SeatedPlayer].
extension SeatedPlayerPatterns on SeatedPlayer {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeatedPlayer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeatedPlayer() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeatedPlayer value)  $default,){
final _that = this;
switch (_that) {
case _SeatedPlayer():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeatedPlayer value)?  $default,){
final _that = this;
switch (_that) {
case _SeatedPlayer() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int seatIndex,  String userId,  String displayName,  bool isHost,  int tableLosses,  bool isConnected,  DateTime joinedAt,  bool isBot)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeatedPlayer() when $default != null:
return $default(_that.seatIndex,_that.userId,_that.displayName,_that.isHost,_that.tableLosses,_that.isConnected,_that.joinedAt,_that.isBot);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int seatIndex,  String userId,  String displayName,  bool isHost,  int tableLosses,  bool isConnected,  DateTime joinedAt,  bool isBot)  $default,) {final _that = this;
switch (_that) {
case _SeatedPlayer():
return $default(_that.seatIndex,_that.userId,_that.displayName,_that.isHost,_that.tableLosses,_that.isConnected,_that.joinedAt,_that.isBot);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int seatIndex,  String userId,  String displayName,  bool isHost,  int tableLosses,  bool isConnected,  DateTime joinedAt,  bool isBot)?  $default,) {final _that = this;
switch (_that) {
case _SeatedPlayer() when $default != null:
return $default(_that.seatIndex,_that.userId,_that.displayName,_that.isHost,_that.tableLosses,_that.isConnected,_that.joinedAt,_that.isBot);case _:
  return null;

}
}

}

/// @nodoc


class _SeatedPlayer implements SeatedPlayer {
  const _SeatedPlayer({required this.seatIndex, required this.userId, required this.displayName, required this.isHost, required this.tableLosses, required this.isConnected, required this.joinedAt, this.isBot = false});
  

@override final  int seatIndex;
@override final  String userId;
@override final  String displayName;
@override final  bool isHost;
@override final  int tableLosses;
@override final  bool isConnected;
@override final  DateTime joinedAt;
/// Server-driven bot seat (`bot:XXXX` id): never the viewer or the host.
@override@JsonKey() final  bool isBot;

/// Create a copy of SeatedPlayer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeatedPlayerCopyWith<_SeatedPlayer> get copyWith => __$SeatedPlayerCopyWithImpl<_SeatedPlayer>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeatedPlayer&&(identical(other.seatIndex, seatIndex) || other.seatIndex == seatIndex)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.isHost, isHost) || other.isHost == isHost)&&(identical(other.tableLosses, tableLosses) || other.tableLosses == tableLosses)&&(identical(other.isConnected, isConnected) || other.isConnected == isConnected)&&(identical(other.joinedAt, joinedAt) || other.joinedAt == joinedAt)&&(identical(other.isBot, isBot) || other.isBot == isBot));
}


@override
int get hashCode {
    return Object.hash(runtimeType,seatIndex,userId,displayName,isHost,tableLosses,isConnected,joinedAt,isBot);
}

@override
String toString() {
    return 'SeatedPlayer(seatIndex: $seatIndex, userId: $userId, displayName: $displayName, isHost: $isHost, tableLosses: $tableLosses, isConnected: $isConnected, joinedAt: $joinedAt, isBot: $isBot)';
}


}

/// @nodoc
abstract mixin class _$SeatedPlayerCopyWith<$Res> implements $SeatedPlayerCopyWith<$Res> {
  factory _$SeatedPlayerCopyWith(_SeatedPlayer value, $Res Function(_SeatedPlayer) _then) = __$SeatedPlayerCopyWithImpl;
@override @useResult
$Res call({
 int seatIndex, String userId, String displayName, bool isHost, int tableLosses, bool isConnected, DateTime joinedAt, bool isBot
});




}
/// @nodoc
class __$SeatedPlayerCopyWithImpl<$Res>
    implements _$SeatedPlayerCopyWith<$Res> {
  __$SeatedPlayerCopyWithImpl(this._self, this._then);

  final _SeatedPlayer _self;
  final $Res Function(_SeatedPlayer) _then;

/// Create a copy of SeatedPlayer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? seatIndex = null,Object? userId = null,Object? displayName = null,Object? isHost = null,Object? tableLosses = null,Object? isConnected = null,Object? joinedAt = null,Object? isBot = null,}) {
  return _then(_SeatedPlayer(
seatIndex: null == seatIndex ? _self.seatIndex : seatIndex // ignore: cast_nullable_to_non_nullable
as int,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,isHost: null == isHost ? _self.isHost : isHost // ignore: cast_nullable_to_non_nullable
as bool,tableLosses: null == tableLosses ? _self.tableLosses : tableLosses // ignore: cast_nullable_to_non_nullable
as int,isConnected: null == isConnected ? _self.isConnected : isConnected // ignore: cast_nullable_to_non_nullable
as bool,joinedAt: null == joinedAt ? _self.joinedAt : joinedAt // ignore: cast_nullable_to_non_nullable
as DateTime,isBot: null == isBot ? _self.isBot : isBot // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$TableInvite {

 String get inviteId; String get tableId; String get inviterUserId; String get inviterDisplayName; String get inviteeUserId; String get inviteeDisplayName; TableInviteStatus get status; DateTime get createdAt; DateTime get expiresAt;
/// Create a copy of TableInvite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TableInviteCopyWith<TableInvite> get copyWith => _$TableInviteCopyWithImpl<TableInvite>(this as TableInvite, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TableInvite;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TableInvite&&(identical(other.inviteId, _this.inviteId) || other.inviteId == _this.inviteId)&&(identical(other.tableId, _this.tableId) || other.tableId == _this.tableId)&&(identical(other.inviterUserId, _this.inviterUserId) || other.inviterUserId == _this.inviterUserId)&&(identical(other.inviterDisplayName, _this.inviterDisplayName) || other.inviterDisplayName == _this.inviterDisplayName)&&(identical(other.inviteeUserId, _this.inviteeUserId) || other.inviteeUserId == _this.inviteeUserId)&&(identical(other.inviteeDisplayName, _this.inviteeDisplayName) || other.inviteeDisplayName == _this.inviteeDisplayName)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt));
}


@override
int get hashCode {
  final _this = this as TableInvite;
  return Object.hash(runtimeType,_this.inviteId,_this.tableId,_this.inviterUserId,_this.inviterDisplayName,_this.inviteeUserId,_this.inviteeDisplayName,_this.status,_this.createdAt,_this.expiresAt);
}

@override
String toString() {
  final _this = this as TableInvite;
  return 'TableInvite(inviteId: ${_this.inviteId}, tableId: ${_this.tableId}, inviterUserId: ${_this.inviterUserId}, inviterDisplayName: ${_this.inviterDisplayName}, inviteeUserId: ${_this.inviteeUserId}, inviteeDisplayName: ${_this.inviteeDisplayName}, status: ${_this.status}, createdAt: ${_this.createdAt}, expiresAt: ${_this.expiresAt})';
}


}

/// @nodoc
abstract mixin class $TableInviteCopyWith<$Res>  {
  factory $TableInviteCopyWith(TableInvite value, $Res Function(TableInvite) _then) = _$TableInviteCopyWithImpl;
@useResult
$Res call({
 String inviteId, String tableId, String inviterUserId, String inviterDisplayName, String inviteeUserId, String inviteeDisplayName, TableInviteStatus status, DateTime createdAt, DateTime expiresAt
});




}
/// @nodoc
class _$TableInviteCopyWithImpl<$Res>
    implements $TableInviteCopyWith<$Res> {
  _$TableInviteCopyWithImpl(this._self, this._then);

  final TableInvite _self;
  final $Res Function(TableInvite) _then;

/// Create a copy of TableInvite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? inviteId = null,Object? tableId = null,Object? inviterUserId = null,Object? inviterDisplayName = null,Object? inviteeUserId = null,Object? inviteeDisplayName = null,Object? status = null,Object? createdAt = null,Object? expiresAt = null,}) {
  return _then(TableInvite(
inviteId: null == inviteId ? _self.inviteId : inviteId // ignore: cast_nullable_to_non_nullable
as String,tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,inviterUserId: null == inviterUserId ? _self.inviterUserId : inviterUserId // ignore: cast_nullable_to_non_nullable
as String,inviterDisplayName: null == inviterDisplayName ? _self.inviterDisplayName : inviterDisplayName // ignore: cast_nullable_to_non_nullable
as String,inviteeUserId: null == inviteeUserId ? _self.inviteeUserId : inviteeUserId // ignore: cast_nullable_to_non_nullable
as String,inviteeDisplayName: null == inviteeDisplayName ? _self.inviteeDisplayName : inviteeDisplayName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TableInviteStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [TableInvite].
extension TableInvitePatterns on TableInvite {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TableInvite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TableInvite() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TableInvite value)  $default,){
final _that = this;
switch (_that) {
case _TableInvite():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TableInvite value)?  $default,){
final _that = this;
switch (_that) {
case _TableInvite() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String inviteId,  String tableId,  String inviterUserId,  String inviterDisplayName,  String inviteeUserId,  String inviteeDisplayName,  TableInviteStatus status,  DateTime createdAt,  DateTime expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TableInvite() when $default != null:
return $default(_that.inviteId,_that.tableId,_that.inviterUserId,_that.inviterDisplayName,_that.inviteeUserId,_that.inviteeDisplayName,_that.status,_that.createdAt,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String inviteId,  String tableId,  String inviterUserId,  String inviterDisplayName,  String inviteeUserId,  String inviteeDisplayName,  TableInviteStatus status,  DateTime createdAt,  DateTime expiresAt)  $default,) {final _that = this;
switch (_that) {
case _TableInvite():
return $default(_that.inviteId,_that.tableId,_that.inviterUserId,_that.inviterDisplayName,_that.inviteeUserId,_that.inviteeDisplayName,_that.status,_that.createdAt,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String inviteId,  String tableId,  String inviterUserId,  String inviterDisplayName,  String inviteeUserId,  String inviteeDisplayName,  TableInviteStatus status,  DateTime createdAt,  DateTime expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _TableInvite() when $default != null:
return $default(_that.inviteId,_that.tableId,_that.inviterUserId,_that.inviterDisplayName,_that.inviteeUserId,_that.inviteeDisplayName,_that.status,_that.createdAt,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc


class _TableInvite implements TableInvite {
  const _TableInvite({required this.inviteId, required this.tableId, required this.inviterUserId, required this.inviterDisplayName, required this.inviteeUserId, required this.inviteeDisplayName, required this.status, required this.createdAt, required this.expiresAt});
  

@override final  String inviteId;
@override final  String tableId;
@override final  String inviterUserId;
@override final  String inviterDisplayName;
@override final  String inviteeUserId;
@override final  String inviteeDisplayName;
@override final  TableInviteStatus status;
@override final  DateTime createdAt;
@override final  DateTime expiresAt;

/// Create a copy of TableInvite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TableInviteCopyWith<_TableInvite> get copyWith => __$TableInviteCopyWithImpl<_TableInvite>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TableInvite&&(identical(other.inviteId, inviteId) || other.inviteId == inviteId)&&(identical(other.tableId, tableId) || other.tableId == tableId)&&(identical(other.inviterUserId, inviterUserId) || other.inviterUserId == inviterUserId)&&(identical(other.inviterDisplayName, inviterDisplayName) || other.inviterDisplayName == inviterDisplayName)&&(identical(other.inviteeUserId, inviteeUserId) || other.inviteeUserId == inviteeUserId)&&(identical(other.inviteeDisplayName, inviteeDisplayName) || other.inviteeDisplayName == inviteeDisplayName)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,inviteId,tableId,inviterUserId,inviterDisplayName,inviteeUserId,inviteeDisplayName,status,createdAt,expiresAt);
}

@override
String toString() {
    return 'TableInvite(inviteId: $inviteId, tableId: $tableId, inviterUserId: $inviterUserId, inviterDisplayName: $inviterDisplayName, inviteeUserId: $inviteeUserId, inviteeDisplayName: $inviteeDisplayName, status: $status, createdAt: $createdAt, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$TableInviteCopyWith<$Res> implements $TableInviteCopyWith<$Res> {
  factory _$TableInviteCopyWith(_TableInvite value, $Res Function(_TableInvite) _then) = __$TableInviteCopyWithImpl;
@override @useResult
$Res call({
 String inviteId, String tableId, String inviterUserId, String inviterDisplayName, String inviteeUserId, String inviteeDisplayName, TableInviteStatus status, DateTime createdAt, DateTime expiresAt
});




}
/// @nodoc
class __$TableInviteCopyWithImpl<$Res>
    implements _$TableInviteCopyWith<$Res> {
  __$TableInviteCopyWithImpl(this._self, this._then);

  final _TableInvite _self;
  final $Res Function(_TableInvite) _then;

/// Create a copy of TableInvite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? inviteId = null,Object? tableId = null,Object? inviterUserId = null,Object? inviterDisplayName = null,Object? inviteeUserId = null,Object? inviteeDisplayName = null,Object? status = null,Object? createdAt = null,Object? expiresAt = null,}) {
  return _then(_TableInvite(
inviteId: null == inviteId ? _self.inviteId : inviteId // ignore: cast_nullable_to_non_nullable
as String,tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,inviterUserId: null == inviterUserId ? _self.inviterUserId : inviterUserId // ignore: cast_nullable_to_non_nullable
as String,inviterDisplayName: null == inviterDisplayName ? _self.inviterDisplayName : inviterDisplayName // ignore: cast_nullable_to_non_nullable
as String,inviteeUserId: null == inviteeUserId ? _self.inviteeUserId : inviteeUserId // ignore: cast_nullable_to_non_nullable
as String,inviteeDisplayName: null == inviteeDisplayName ? _self.inviteeDisplayName : inviteeDisplayName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TableInviteStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

/// @nodoc
mixin _$TableLobby {

 String get tableId; String get hostUserId; TableStatus get status; int get maxPlayers; List<SeatedPlayer> get players; List<TableInvite> get pendingInvites; DateTime get updatedAt; String? get activeMatchId;
/// Create a copy of TableLobby
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TableLobbyCopyWith<TableLobby> get copyWith => _$TableLobbyCopyWithImpl<TableLobby>(this as TableLobby, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TableLobby;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TableLobby&&(identical(other.tableId, _this.tableId) || other.tableId == _this.tableId)&&(identical(other.hostUserId, _this.hostUserId) || other.hostUserId == _this.hostUserId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.maxPlayers, _this.maxPlayers) || other.maxPlayers == _this.maxPlayers)&&const DeepCollectionEquality().equals(other.players, _this.players)&&const DeepCollectionEquality().equals(other.pendingInvites, _this.pendingInvites)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.activeMatchId, _this.activeMatchId) || other.activeMatchId == _this.activeMatchId));
}


@override
int get hashCode {
  final _this = this as TableLobby;
  return Object.hash(runtimeType,_this.tableId,_this.hostUserId,_this.status,_this.maxPlayers,const DeepCollectionEquality().hash(_this.players),const DeepCollectionEquality().hash(_this.pendingInvites),_this.updatedAt,_this.activeMatchId);
}

@override
String toString() {
  final _this = this as TableLobby;
  return 'TableLobby(tableId: ${_this.tableId}, hostUserId: ${_this.hostUserId}, status: ${_this.status}, maxPlayers: ${_this.maxPlayers}, players: ${_this.players}, pendingInvites: ${_this.pendingInvites}, updatedAt: ${_this.updatedAt}, activeMatchId: ${_this.activeMatchId})';
}


}

/// @nodoc
abstract mixin class $TableLobbyCopyWith<$Res>  {
  factory $TableLobbyCopyWith(TableLobby value, $Res Function(TableLobby) _then) = _$TableLobbyCopyWithImpl;
@useResult
$Res call({
 String tableId, String hostUserId, TableStatus status, int maxPlayers, List<SeatedPlayer> players, List<TableInvite> pendingInvites, DateTime updatedAt, String? activeMatchId
});




}
/// @nodoc
class _$TableLobbyCopyWithImpl<$Res>
    implements $TableLobbyCopyWith<$Res> {
  _$TableLobbyCopyWithImpl(this._self, this._then);

  final TableLobby _self;
  final $Res Function(TableLobby) _then;

/// Create a copy of TableLobby
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tableId = null,Object? hostUserId = null,Object? status = null,Object? maxPlayers = null,Object? players = null,Object? pendingInvites = null,Object? updatedAt = null,Object? activeMatchId = freezed,}) {
  return _then(TableLobby(
tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,hostUserId: null == hostUserId ? _self.hostUserId : hostUserId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TableStatus,maxPlayers: null == maxPlayers ? _self.maxPlayers : maxPlayers // ignore: cast_nullable_to_non_nullable
as int,players: null == players ? _self.players : players // ignore: cast_nullable_to_non_nullable
as List<SeatedPlayer>,pendingInvites: null == pendingInvites ? _self.pendingInvites : pendingInvites // ignore: cast_nullable_to_non_nullable
as List<TableInvite>,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,activeMatchId: freezed == activeMatchId ? _self.activeMatchId : activeMatchId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TableLobby].
extension TableLobbyPatterns on TableLobby {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TableLobby value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TableLobby() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TableLobby value)  $default,){
final _that = this;
switch (_that) {
case _TableLobby():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TableLobby value)?  $default,){
final _that = this;
switch (_that) {
case _TableLobby() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String tableId,  String hostUserId,  TableStatus status,  int maxPlayers,  List<SeatedPlayer> players,  List<TableInvite> pendingInvites,  DateTime updatedAt,  String? activeMatchId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TableLobby() when $default != null:
return $default(_that.tableId,_that.hostUserId,_that.status,_that.maxPlayers,_that.players,_that.pendingInvites,_that.updatedAt,_that.activeMatchId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String tableId,  String hostUserId,  TableStatus status,  int maxPlayers,  List<SeatedPlayer> players,  List<TableInvite> pendingInvites,  DateTime updatedAt,  String? activeMatchId)  $default,) {final _that = this;
switch (_that) {
case _TableLobby():
return $default(_that.tableId,_that.hostUserId,_that.status,_that.maxPlayers,_that.players,_that.pendingInvites,_that.updatedAt,_that.activeMatchId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String tableId,  String hostUserId,  TableStatus status,  int maxPlayers,  List<SeatedPlayer> players,  List<TableInvite> pendingInvites,  DateTime updatedAt,  String? activeMatchId)?  $default,) {final _that = this;
switch (_that) {
case _TableLobby() when $default != null:
return $default(_that.tableId,_that.hostUserId,_that.status,_that.maxPlayers,_that.players,_that.pendingInvites,_that.updatedAt,_that.activeMatchId);case _:
  return null;

}
}

}

/// @nodoc


class _TableLobby extends TableLobby {
  const _TableLobby({required this.tableId, required this.hostUserId, required this.status, required this.maxPlayers, required  List<SeatedPlayer> players, required  List<TableInvite> pendingInvites, required this.updatedAt, this.activeMatchId}): _players = players,_pendingInvites = pendingInvites,super._();
  

@override final  String tableId;
@override final  String hostUserId;
@override final  TableStatus status;
@override final  int maxPlayers;
 final  List<SeatedPlayer> _players;
@override List<SeatedPlayer> get players {
  if (_players is EqualUnmodifiableListView) return _players;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_players);
}

 final  List<TableInvite> _pendingInvites;
@override List<TableInvite> get pendingInvites {
  if (_pendingInvites is EqualUnmodifiableListView) return _pendingInvites;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingInvites);
}

@override final  DateTime updatedAt;
@override final  String? activeMatchId;

/// Create a copy of TableLobby
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TableLobbyCopyWith<_TableLobby> get copyWith => __$TableLobbyCopyWithImpl<_TableLobby>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TableLobby&&(identical(other.tableId, tableId) || other.tableId == tableId)&&(identical(other.hostUserId, hostUserId) || other.hostUserId == hostUserId)&&(identical(other.status, status) || other.status == status)&&(identical(other.maxPlayers, maxPlayers) || other.maxPlayers == maxPlayers)&&const DeepCollectionEquality().equals(other.players, _players)&&const DeepCollectionEquality().equals(other.pendingInvites, _pendingInvites)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.activeMatchId, activeMatchId) || other.activeMatchId == activeMatchId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,tableId,hostUserId,status,maxPlayers,const DeepCollectionEquality().hash(_players),const DeepCollectionEquality().hash(_pendingInvites),updatedAt,activeMatchId);
}

@override
String toString() {
    return 'TableLobby(tableId: $tableId, hostUserId: $hostUserId, status: $status, maxPlayers: $maxPlayers, players: $players, pendingInvites: $pendingInvites, updatedAt: $updatedAt, activeMatchId: $activeMatchId)';
}


}

/// @nodoc
abstract mixin class _$TableLobbyCopyWith<$Res> implements $TableLobbyCopyWith<$Res> {
  factory _$TableLobbyCopyWith(_TableLobby value, $Res Function(_TableLobby) _then) = __$TableLobbyCopyWithImpl;
@override @useResult
$Res call({
 String tableId, String hostUserId, TableStatus status, int maxPlayers, List<SeatedPlayer> players, List<TableInvite> pendingInvites, DateTime updatedAt, String? activeMatchId
});




}
/// @nodoc
class __$TableLobbyCopyWithImpl<$Res>
    implements _$TableLobbyCopyWith<$Res> {
  __$TableLobbyCopyWithImpl(this._self, this._then);

  final _TableLobby _self;
  final $Res Function(_TableLobby) _then;

/// Create a copy of TableLobby
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tableId = null,Object? hostUserId = null,Object? status = null,Object? maxPlayers = null,Object? players = null,Object? pendingInvites = null,Object? updatedAt = null,Object? activeMatchId = freezed,}) {
  return _then(_TableLobby(
tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,hostUserId: null == hostUserId ? _self.hostUserId : hostUserId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TableStatus,maxPlayers: null == maxPlayers ? _self.maxPlayers : maxPlayers // ignore: cast_nullable_to_non_nullable
as int,players: null == players ? _self._players : players // ignore: cast_nullable_to_non_nullable
as List<SeatedPlayer>,pendingInvites: null == pendingInvites ? _self._pendingInvites : pendingInvites // ignore: cast_nullable_to_non_nullable
as List<TableInvite>,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,activeMatchId: freezed == activeMatchId ? _self.activeMatchId : activeMatchId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$PlayerSearchResult {

 String get userId; String get guestCode; String get displayName; PlayerAvailability get availability;
/// Create a copy of PlayerSearchResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlayerSearchResultCopyWith<PlayerSearchResult> get copyWith => _$PlayerSearchResultCopyWithImpl<PlayerSearchResult>(this as PlayerSearchResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PlayerSearchResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlayerSearchResult&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.guestCode, _this.guestCode) || other.guestCode == _this.guestCode)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.availability, _this.availability) || other.availability == _this.availability));
}


@override
int get hashCode {
  final _this = this as PlayerSearchResult;
  return Object.hash(runtimeType,_this.userId,_this.guestCode,_this.displayName,_this.availability);
}

@override
String toString() {
  final _this = this as PlayerSearchResult;
  return 'PlayerSearchResult(userId: ${_this.userId}, guestCode: ${_this.guestCode}, displayName: ${_this.displayName}, availability: ${_this.availability})';
}


}

/// @nodoc
abstract mixin class $PlayerSearchResultCopyWith<$Res>  {
  factory $PlayerSearchResultCopyWith(PlayerSearchResult value, $Res Function(PlayerSearchResult) _then) = _$PlayerSearchResultCopyWithImpl;
@useResult
$Res call({
 String userId, String guestCode, String displayName, PlayerAvailability availability
});




}
/// @nodoc
class _$PlayerSearchResultCopyWithImpl<$Res>
    implements $PlayerSearchResultCopyWith<$Res> {
  _$PlayerSearchResultCopyWithImpl(this._self, this._then);

  final PlayerSearchResult _self;
  final $Res Function(PlayerSearchResult) _then;

/// Create a copy of PlayerSearchResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? guestCode = null,Object? displayName = null,Object? availability = null,}) {
  return _then(PlayerSearchResult(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,guestCode: null == guestCode ? _self.guestCode : guestCode // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,availability: null == availability ? _self.availability : availability // ignore: cast_nullable_to_non_nullable
as PlayerAvailability,
  ));
}

}


/// Adds pattern-matching-related methods to [PlayerSearchResult].
extension PlayerSearchResultPatterns on PlayerSearchResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlayerSearchResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlayerSearchResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlayerSearchResult value)  $default,){
final _that = this;
switch (_that) {
case _PlayerSearchResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlayerSearchResult value)?  $default,){
final _that = this;
switch (_that) {
case _PlayerSearchResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId,  String guestCode,  String displayName,  PlayerAvailability availability)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlayerSearchResult() when $default != null:
return $default(_that.userId,_that.guestCode,_that.displayName,_that.availability);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId,  String guestCode,  String displayName,  PlayerAvailability availability)  $default,) {final _that = this;
switch (_that) {
case _PlayerSearchResult():
return $default(_that.userId,_that.guestCode,_that.displayName,_that.availability);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId,  String guestCode,  String displayName,  PlayerAvailability availability)?  $default,) {final _that = this;
switch (_that) {
case _PlayerSearchResult() when $default != null:
return $default(_that.userId,_that.guestCode,_that.displayName,_that.availability);case _:
  return null;

}
}

}

/// @nodoc


class _PlayerSearchResult implements PlayerSearchResult {
  const _PlayerSearchResult({required this.userId, required this.guestCode, required this.displayName, required this.availability});
  

@override final  String userId;
@override final  String guestCode;
@override final  String displayName;
@override final  PlayerAvailability availability;

/// Create a copy of PlayerSearchResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlayerSearchResultCopyWith<_PlayerSearchResult> get copyWith => __$PlayerSearchResultCopyWithImpl<_PlayerSearchResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlayerSearchResult&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.guestCode, guestCode) || other.guestCode == guestCode)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.availability, availability) || other.availability == availability));
}


@override
int get hashCode {
    return Object.hash(runtimeType,userId,guestCode,displayName,availability);
}

@override
String toString() {
    return 'PlayerSearchResult(userId: $userId, guestCode: $guestCode, displayName: $displayName, availability: $availability)';
}


}

/// @nodoc
abstract mixin class _$PlayerSearchResultCopyWith<$Res> implements $PlayerSearchResultCopyWith<$Res> {
  factory _$PlayerSearchResultCopyWith(_PlayerSearchResult value, $Res Function(_PlayerSearchResult) _then) = __$PlayerSearchResultCopyWithImpl;
@override @useResult
$Res call({
 String userId, String guestCode, String displayName, PlayerAvailability availability
});




}
/// @nodoc
class __$PlayerSearchResultCopyWithImpl<$Res>
    implements _$PlayerSearchResultCopyWith<$Res> {
  __$PlayerSearchResultCopyWithImpl(this._self, this._then);

  final _PlayerSearchResult _self;
  final $Res Function(_PlayerSearchResult) _then;

/// Create a copy of PlayerSearchResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? guestCode = null,Object? displayName = null,Object? availability = null,}) {
  return _then(_PlayerSearchResult(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,guestCode: null == guestCode ? _self.guestCode : guestCode // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,availability: null == availability ? _self.availability : availability // ignore: cast_nullable_to_non_nullable
as PlayerAvailability,
  ));
}


}

/// @nodoc
mixin _$RespondInviteResult {

 TableInviteStatus get status; TableLobby? get lobby;
/// Create a copy of RespondInviteResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RespondInviteResultCopyWith<RespondInviteResult> get copyWith => _$RespondInviteResultCopyWithImpl<RespondInviteResult>(this as RespondInviteResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RespondInviteResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RespondInviteResult&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.lobby, _this.lobby) || other.lobby == _this.lobby));
}


@override
int get hashCode {
  final _this = this as RespondInviteResult;
  return Object.hash(runtimeType,_this.status,_this.lobby);
}

@override
String toString() {
  final _this = this as RespondInviteResult;
  return 'RespondInviteResult(status: ${_this.status}, lobby: ${_this.lobby})';
}


}

/// @nodoc
abstract mixin class $RespondInviteResultCopyWith<$Res>  {
  factory $RespondInviteResultCopyWith(RespondInviteResult value, $Res Function(RespondInviteResult) _then) = _$RespondInviteResultCopyWithImpl;
@useResult
$Res call({
 TableInviteStatus status, TableLobby? lobby
});


$TableLobbyCopyWith<$Res>? get lobby;

}
/// @nodoc
class _$RespondInviteResultCopyWithImpl<$Res>
    implements $RespondInviteResultCopyWith<$Res> {
  _$RespondInviteResultCopyWithImpl(this._self, this._then);

  final RespondInviteResult _self;
  final $Res Function(RespondInviteResult) _then;

/// Create a copy of RespondInviteResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? lobby = freezed,}) {
  return _then(RespondInviteResult(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TableInviteStatus,lobby: freezed == lobby ? _self.lobby : lobby // ignore: cast_nullable_to_non_nullable
as TableLobby?,
  ));
}
/// Create a copy of RespondInviteResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableLobbyCopyWith<$Res>? get lobby {
    if (_self.lobby == null) {
    return null;
  }

  return $TableLobbyCopyWith<$Res>(_self.lobby!, (value) {
    return _then(_self.copyWith(lobby: value));
  });
}
}


/// Adds pattern-matching-related methods to [RespondInviteResult].
extension RespondInviteResultPatterns on RespondInviteResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RespondInviteResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RespondInviteResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RespondInviteResult value)  $default,){
final _that = this;
switch (_that) {
case _RespondInviteResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RespondInviteResult value)?  $default,){
final _that = this;
switch (_that) {
case _RespondInviteResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TableInviteStatus status,  TableLobby? lobby)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RespondInviteResult() when $default != null:
return $default(_that.status,_that.lobby);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TableInviteStatus status,  TableLobby? lobby)  $default,) {final _that = this;
switch (_that) {
case _RespondInviteResult():
return $default(_that.status,_that.lobby);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TableInviteStatus status,  TableLobby? lobby)?  $default,) {final _that = this;
switch (_that) {
case _RespondInviteResult() when $default != null:
return $default(_that.status,_that.lobby);case _:
  return null;

}
}

}

/// @nodoc


class _RespondInviteResult implements RespondInviteResult {
  const _RespondInviteResult({required this.status, this.lobby});
  

@override final  TableInviteStatus status;
@override final  TableLobby? lobby;

/// Create a copy of RespondInviteResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RespondInviteResultCopyWith<_RespondInviteResult> get copyWith => __$RespondInviteResultCopyWithImpl<_RespondInviteResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RespondInviteResult&&(identical(other.status, status) || other.status == status)&&(identical(other.lobby, lobby) || other.lobby == lobby));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,lobby);
}

@override
String toString() {
    return 'RespondInviteResult(status: $status, lobby: $lobby)';
}


}

/// @nodoc
abstract mixin class _$RespondInviteResultCopyWith<$Res> implements $RespondInviteResultCopyWith<$Res> {
  factory _$RespondInviteResultCopyWith(_RespondInviteResult value, $Res Function(_RespondInviteResult) _then) = __$RespondInviteResultCopyWithImpl;
@override @useResult
$Res call({
 TableInviteStatus status, TableLobby? lobby
});


@override $TableLobbyCopyWith<$Res>? get lobby;

}
/// @nodoc
class __$RespondInviteResultCopyWithImpl<$Res>
    implements _$RespondInviteResultCopyWith<$Res> {
  __$RespondInviteResultCopyWithImpl(this._self, this._then);

  final _RespondInviteResult _self;
  final $Res Function(_RespondInviteResult) _then;

/// Create a copy of RespondInviteResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? lobby = freezed,}) {
  return _then(_RespondInviteResult(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TableInviteStatus,lobby: freezed == lobby ? _self.lobby : lobby // ignore: cast_nullable_to_non_nullable
as TableLobby?,
  ));
}

/// Create a copy of RespondInviteResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableLobbyCopyWith<$Res>? get lobby {
    if (_self.lobby == null) {
    return null;
  }

  return $TableLobbyCopyWith<$Res>(_self.lobby!, (value) {
    return _then(_self.copyWith(lobby: value));
  });
}
}

/// @nodoc
mixin _$StartMatchResult {

 TableLobby get lobby; String get matchId; String? get handChannelTopic;
/// Create a copy of StartMatchResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StartMatchResultCopyWith<StartMatchResult> get copyWith => _$StartMatchResultCopyWithImpl<StartMatchResult>(this as StartMatchResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StartMatchResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StartMatchResult&&(identical(other.lobby, _this.lobby) || other.lobby == _this.lobby)&&(identical(other.matchId, _this.matchId) || other.matchId == _this.matchId)&&(identical(other.handChannelTopic, _this.handChannelTopic) || other.handChannelTopic == _this.handChannelTopic));
}


@override
int get hashCode {
  final _this = this as StartMatchResult;
  return Object.hash(runtimeType,_this.lobby,_this.matchId,_this.handChannelTopic);
}

@override
String toString() {
  final _this = this as StartMatchResult;
  return 'StartMatchResult(lobby: ${_this.lobby}, matchId: ${_this.matchId}, handChannelTopic: ${_this.handChannelTopic})';
}


}

/// @nodoc
abstract mixin class $StartMatchResultCopyWith<$Res>  {
  factory $StartMatchResultCopyWith(StartMatchResult value, $Res Function(StartMatchResult) _then) = _$StartMatchResultCopyWithImpl;
@useResult
$Res call({
 TableLobby lobby, String matchId, String? handChannelTopic
});


$TableLobbyCopyWith<$Res> get lobby;

}
/// @nodoc
class _$StartMatchResultCopyWithImpl<$Res>
    implements $StartMatchResultCopyWith<$Res> {
  _$StartMatchResultCopyWithImpl(this._self, this._then);

  final StartMatchResult _self;
  final $Res Function(StartMatchResult) _then;

/// Create a copy of StartMatchResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? lobby = null,Object? matchId = null,Object? handChannelTopic = freezed,}) {
  return _then(StartMatchResult(
lobby: null == lobby ? _self.lobby : lobby // ignore: cast_nullable_to_non_nullable
as TableLobby,matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,handChannelTopic: freezed == handChannelTopic ? _self.handChannelTopic : handChannelTopic // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of StartMatchResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableLobbyCopyWith<$Res> get lobby {
  
  return $TableLobbyCopyWith<$Res>(_self.lobby, (value) {
    return _then(_self.copyWith(lobby: value));
  });
}
}


/// Adds pattern-matching-related methods to [StartMatchResult].
extension StartMatchResultPatterns on StartMatchResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StartMatchResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StartMatchResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StartMatchResult value)  $default,){
final _that = this;
switch (_that) {
case _StartMatchResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StartMatchResult value)?  $default,){
final _that = this;
switch (_that) {
case _StartMatchResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TableLobby lobby,  String matchId,  String? handChannelTopic)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StartMatchResult() when $default != null:
return $default(_that.lobby,_that.matchId,_that.handChannelTopic);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TableLobby lobby,  String matchId,  String? handChannelTopic)  $default,) {final _that = this;
switch (_that) {
case _StartMatchResult():
return $default(_that.lobby,_that.matchId,_that.handChannelTopic);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TableLobby lobby,  String matchId,  String? handChannelTopic)?  $default,) {final _that = this;
switch (_that) {
case _StartMatchResult() when $default != null:
return $default(_that.lobby,_that.matchId,_that.handChannelTopic);case _:
  return null;

}
}

}

/// @nodoc


class _StartMatchResult implements StartMatchResult {
  const _StartMatchResult({required this.lobby, required this.matchId, this.handChannelTopic});
  

@override final  TableLobby lobby;
@override final  String matchId;
@override final  String? handChannelTopic;

/// Create a copy of StartMatchResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StartMatchResultCopyWith<_StartMatchResult> get copyWith => __$StartMatchResultCopyWithImpl<_StartMatchResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StartMatchResult&&(identical(other.lobby, lobby) || other.lobby == lobby)&&(identical(other.matchId, matchId) || other.matchId == matchId)&&(identical(other.handChannelTopic, handChannelTopic) || other.handChannelTopic == handChannelTopic));
}


@override
int get hashCode {
    return Object.hash(runtimeType,lobby,matchId,handChannelTopic);
}

@override
String toString() {
    return 'StartMatchResult(lobby: $lobby, matchId: $matchId, handChannelTopic: $handChannelTopic)';
}


}

/// @nodoc
abstract mixin class _$StartMatchResultCopyWith<$Res> implements $StartMatchResultCopyWith<$Res> {
  factory _$StartMatchResultCopyWith(_StartMatchResult value, $Res Function(_StartMatchResult) _then) = __$StartMatchResultCopyWithImpl;
@override @useResult
$Res call({
 TableLobby lobby, String matchId, String? handChannelTopic
});


@override $TableLobbyCopyWith<$Res> get lobby;

}
/// @nodoc
class __$StartMatchResultCopyWithImpl<$Res>
    implements _$StartMatchResultCopyWith<$Res> {
  __$StartMatchResultCopyWithImpl(this._self, this._then);

  final _StartMatchResult _self;
  final $Res Function(_StartMatchResult) _then;

/// Create a copy of StartMatchResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? lobby = null,Object? matchId = null,Object? handChannelTopic = freezed,}) {
  return _then(_StartMatchResult(
lobby: null == lobby ? _self.lobby : lobby // ignore: cast_nullable_to_non_nullable
as TableLobby,matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,handChannelTopic: freezed == handChannelTopic ? _self.handChannelTopic : handChannelTopic // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of StartMatchResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableLobbyCopyWith<$Res> get lobby {
  
  return $TableLobbyCopyWith<$Res>(_self.lobby, (value) {
    return _then(_self.copyWith(lobby: value));
  });
}
}

// dart format on
