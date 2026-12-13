// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'match_history_record.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MatchHistoryPlayerSummary {

 int get seatIndex; String get userId; String get displayName; int get finalMatchScore; int get tableLossesAfter; bool get isWinner; bool get isLoser;/// Server-driven bot seat (`bot:XXXX` id).
 bool get isBot;
/// Create a copy of MatchHistoryPlayerSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MatchHistoryPlayerSummaryCopyWith<MatchHistoryPlayerSummary> get copyWith => _$MatchHistoryPlayerSummaryCopyWithImpl<MatchHistoryPlayerSummary>(this as MatchHistoryPlayerSummary, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MatchHistoryPlayerSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MatchHistoryPlayerSummary&&(identical(other.seatIndex, _this.seatIndex) || other.seatIndex == _this.seatIndex)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.finalMatchScore, _this.finalMatchScore) || other.finalMatchScore == _this.finalMatchScore)&&(identical(other.tableLossesAfter, _this.tableLossesAfter) || other.tableLossesAfter == _this.tableLossesAfter)&&(identical(other.isWinner, _this.isWinner) || other.isWinner == _this.isWinner)&&(identical(other.isLoser, _this.isLoser) || other.isLoser == _this.isLoser)&&(identical(other.isBot, _this.isBot) || other.isBot == _this.isBot));
}


@override
int get hashCode {
  final _this = this as MatchHistoryPlayerSummary;
  return Object.hash(runtimeType,_this.seatIndex,_this.userId,_this.displayName,_this.finalMatchScore,_this.tableLossesAfter,_this.isWinner,_this.isLoser,_this.isBot);
}

@override
String toString() {
  final _this = this as MatchHistoryPlayerSummary;
  return 'MatchHistoryPlayerSummary(seatIndex: ${_this.seatIndex}, userId: ${_this.userId}, displayName: ${_this.displayName}, finalMatchScore: ${_this.finalMatchScore}, tableLossesAfter: ${_this.tableLossesAfter}, isWinner: ${_this.isWinner}, isLoser: ${_this.isLoser}, isBot: ${_this.isBot})';
}


}

/// @nodoc
abstract mixin class $MatchHistoryPlayerSummaryCopyWith<$Res>  {
  factory $MatchHistoryPlayerSummaryCopyWith(MatchHistoryPlayerSummary value, $Res Function(MatchHistoryPlayerSummary) _then) = _$MatchHistoryPlayerSummaryCopyWithImpl;
@useResult
$Res call({
 int seatIndex, String userId, String displayName, int finalMatchScore, int tableLossesAfter, bool isWinner, bool isLoser, bool isBot
});




}
/// @nodoc
class _$MatchHistoryPlayerSummaryCopyWithImpl<$Res>
    implements $MatchHistoryPlayerSummaryCopyWith<$Res> {
  _$MatchHistoryPlayerSummaryCopyWithImpl(this._self, this._then);

  final MatchHistoryPlayerSummary _self;
  final $Res Function(MatchHistoryPlayerSummary) _then;

/// Create a copy of MatchHistoryPlayerSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seatIndex = null,Object? userId = null,Object? displayName = null,Object? finalMatchScore = null,Object? tableLossesAfter = null,Object? isWinner = null,Object? isLoser = null,Object? isBot = null,}) {
  return _then(MatchHistoryPlayerSummary(
seatIndex: null == seatIndex ? _self.seatIndex : seatIndex // ignore: cast_nullable_to_non_nullable
as int,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,finalMatchScore: null == finalMatchScore ? _self.finalMatchScore : finalMatchScore // ignore: cast_nullable_to_non_nullable
as int,tableLossesAfter: null == tableLossesAfter ? _self.tableLossesAfter : tableLossesAfter // ignore: cast_nullable_to_non_nullable
as int,isWinner: null == isWinner ? _self.isWinner : isWinner // ignore: cast_nullable_to_non_nullable
as bool,isLoser: null == isLoser ? _self.isLoser : isLoser // ignore: cast_nullable_to_non_nullable
as bool,isBot: null == isBot ? _self.isBot : isBot // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [MatchHistoryPlayerSummary].
extension MatchHistoryPlayerSummaryPatterns on MatchHistoryPlayerSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MatchHistoryPlayerSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MatchHistoryPlayerSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MatchHistoryPlayerSummary value)  $default,){
final _that = this;
switch (_that) {
case _MatchHistoryPlayerSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MatchHistoryPlayerSummary value)?  $default,){
final _that = this;
switch (_that) {
case _MatchHistoryPlayerSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int seatIndex,  String userId,  String displayName,  int finalMatchScore,  int tableLossesAfter,  bool isWinner,  bool isLoser,  bool isBot)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MatchHistoryPlayerSummary() when $default != null:
return $default(_that.seatIndex,_that.userId,_that.displayName,_that.finalMatchScore,_that.tableLossesAfter,_that.isWinner,_that.isLoser,_that.isBot);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int seatIndex,  String userId,  String displayName,  int finalMatchScore,  int tableLossesAfter,  bool isWinner,  bool isLoser,  bool isBot)  $default,) {final _that = this;
switch (_that) {
case _MatchHistoryPlayerSummary():
return $default(_that.seatIndex,_that.userId,_that.displayName,_that.finalMatchScore,_that.tableLossesAfter,_that.isWinner,_that.isLoser,_that.isBot);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int seatIndex,  String userId,  String displayName,  int finalMatchScore,  int tableLossesAfter,  bool isWinner,  bool isLoser,  bool isBot)?  $default,) {final _that = this;
switch (_that) {
case _MatchHistoryPlayerSummary() when $default != null:
return $default(_that.seatIndex,_that.userId,_that.displayName,_that.finalMatchScore,_that.tableLossesAfter,_that.isWinner,_that.isLoser,_that.isBot);case _:
  return null;

}
}

}

/// @nodoc


class _MatchHistoryPlayerSummary implements MatchHistoryPlayerSummary {
  const _MatchHistoryPlayerSummary({required this.seatIndex, required this.userId, required this.displayName, required this.finalMatchScore, required this.tableLossesAfter, required this.isWinner, required this.isLoser, this.isBot = false});
  

@override final  int seatIndex;
@override final  String userId;
@override final  String displayName;
@override final  int finalMatchScore;
@override final  int tableLossesAfter;
@override final  bool isWinner;
@override final  bool isLoser;
/// Server-driven bot seat (`bot:XXXX` id).
@override@JsonKey() final  bool isBot;

/// Create a copy of MatchHistoryPlayerSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MatchHistoryPlayerSummaryCopyWith<_MatchHistoryPlayerSummary> get copyWith => __$MatchHistoryPlayerSummaryCopyWithImpl<_MatchHistoryPlayerSummary>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MatchHistoryPlayerSummary&&(identical(other.seatIndex, seatIndex) || other.seatIndex == seatIndex)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.finalMatchScore, finalMatchScore) || other.finalMatchScore == finalMatchScore)&&(identical(other.tableLossesAfter, tableLossesAfter) || other.tableLossesAfter == tableLossesAfter)&&(identical(other.isWinner, isWinner) || other.isWinner == isWinner)&&(identical(other.isLoser, isLoser) || other.isLoser == isLoser)&&(identical(other.isBot, isBot) || other.isBot == isBot));
}


@override
int get hashCode {
    return Object.hash(runtimeType,seatIndex,userId,displayName,finalMatchScore,tableLossesAfter,isWinner,isLoser,isBot);
}

@override
String toString() {
    return 'MatchHistoryPlayerSummary(seatIndex: $seatIndex, userId: $userId, displayName: $displayName, finalMatchScore: $finalMatchScore, tableLossesAfter: $tableLossesAfter, isWinner: $isWinner, isLoser: $isLoser, isBot: $isBot)';
}


}

/// @nodoc
abstract mixin class _$MatchHistoryPlayerSummaryCopyWith<$Res> implements $MatchHistoryPlayerSummaryCopyWith<$Res> {
  factory _$MatchHistoryPlayerSummaryCopyWith(_MatchHistoryPlayerSummary value, $Res Function(_MatchHistoryPlayerSummary) _then) = __$MatchHistoryPlayerSummaryCopyWithImpl;
@override @useResult
$Res call({
 int seatIndex, String userId, String displayName, int finalMatchScore, int tableLossesAfter, bool isWinner, bool isLoser, bool isBot
});




}
/// @nodoc
class __$MatchHistoryPlayerSummaryCopyWithImpl<$Res>
    implements _$MatchHistoryPlayerSummaryCopyWith<$Res> {
  __$MatchHistoryPlayerSummaryCopyWithImpl(this._self, this._then);

  final _MatchHistoryPlayerSummary _self;
  final $Res Function(_MatchHistoryPlayerSummary) _then;

/// Create a copy of MatchHistoryPlayerSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? seatIndex = null,Object? userId = null,Object? displayName = null,Object? finalMatchScore = null,Object? tableLossesAfter = null,Object? isWinner = null,Object? isLoser = null,Object? isBot = null,}) {
  return _then(_MatchHistoryPlayerSummary(
seatIndex: null == seatIndex ? _self.seatIndex : seatIndex // ignore: cast_nullable_to_non_nullable
as int,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,finalMatchScore: null == finalMatchScore ? _self.finalMatchScore : finalMatchScore // ignore: cast_nullable_to_non_nullable
as int,tableLossesAfter: null == tableLossesAfter ? _self.tableLossesAfter : tableLossesAfter // ignore: cast_nullable_to_non_nullable
as int,isWinner: null == isWinner ? _self.isWinner : isWinner // ignore: cast_nullable_to_non_nullable
as bool,isLoser: null == isLoser ? _self.isLoser : isLoser // ignore: cast_nullable_to_non_nullable
as bool,isBot: null == isBot ? _self.isBot : isBot // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$MatchHistoryRecord {

 String get id; String get tableId; String get matchId; int get matchNumber; String get endReason; List<MatchHistoryPlayerSummary> get players; DateTime get finishedAt;/// True when at least one bot played: the match skips the rating.
 bool get withBots;
/// Create a copy of MatchHistoryRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MatchHistoryRecordCopyWith<MatchHistoryRecord> get copyWith => _$MatchHistoryRecordCopyWithImpl<MatchHistoryRecord>(this as MatchHistoryRecord, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MatchHistoryRecord;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MatchHistoryRecord&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.tableId, _this.tableId) || other.tableId == _this.tableId)&&(identical(other.matchId, _this.matchId) || other.matchId == _this.matchId)&&(identical(other.matchNumber, _this.matchNumber) || other.matchNumber == _this.matchNumber)&&(identical(other.endReason, _this.endReason) || other.endReason == _this.endReason)&&const DeepCollectionEquality().equals(other.players, _this.players)&&(identical(other.finishedAt, _this.finishedAt) || other.finishedAt == _this.finishedAt)&&(identical(other.withBots, _this.withBots) || other.withBots == _this.withBots));
}


@override
int get hashCode {
  final _this = this as MatchHistoryRecord;
  return Object.hash(runtimeType,_this.id,_this.tableId,_this.matchId,_this.matchNumber,_this.endReason,const DeepCollectionEquality().hash(_this.players),_this.finishedAt,_this.withBots);
}

@override
String toString() {
  final _this = this as MatchHistoryRecord;
  return 'MatchHistoryRecord(id: ${_this.id}, tableId: ${_this.tableId}, matchId: ${_this.matchId}, matchNumber: ${_this.matchNumber}, endReason: ${_this.endReason}, players: ${_this.players}, finishedAt: ${_this.finishedAt}, withBots: ${_this.withBots})';
}


}

/// @nodoc
abstract mixin class $MatchHistoryRecordCopyWith<$Res>  {
  factory $MatchHistoryRecordCopyWith(MatchHistoryRecord value, $Res Function(MatchHistoryRecord) _then) = _$MatchHistoryRecordCopyWithImpl;
@useResult
$Res call({
 String id, String tableId, String matchId, int matchNumber, String endReason, List<MatchHistoryPlayerSummary> players, DateTime finishedAt, bool withBots
});




}
/// @nodoc
class _$MatchHistoryRecordCopyWithImpl<$Res>
    implements $MatchHistoryRecordCopyWith<$Res> {
  _$MatchHistoryRecordCopyWithImpl(this._self, this._then);

  final MatchHistoryRecord _self;
  final $Res Function(MatchHistoryRecord) _then;

/// Create a copy of MatchHistoryRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? tableId = null,Object? matchId = null,Object? matchNumber = null,Object? endReason = null,Object? players = null,Object? finishedAt = null,Object? withBots = null,}) {
  return _then(MatchHistoryRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,matchNumber: null == matchNumber ? _self.matchNumber : matchNumber // ignore: cast_nullable_to_non_nullable
as int,endReason: null == endReason ? _self.endReason : endReason // ignore: cast_nullable_to_non_nullable
as String,players: null == players ? _self.players : players // ignore: cast_nullable_to_non_nullable
as List<MatchHistoryPlayerSummary>,finishedAt: null == finishedAt ? _self.finishedAt : finishedAt // ignore: cast_nullable_to_non_nullable
as DateTime,withBots: null == withBots ? _self.withBots : withBots // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [MatchHistoryRecord].
extension MatchHistoryRecordPatterns on MatchHistoryRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MatchHistoryRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MatchHistoryRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MatchHistoryRecord value)  $default,){
final _that = this;
switch (_that) {
case _MatchHistoryRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MatchHistoryRecord value)?  $default,){
final _that = this;
switch (_that) {
case _MatchHistoryRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String tableId,  String matchId,  int matchNumber,  String endReason,  List<MatchHistoryPlayerSummary> players,  DateTime finishedAt,  bool withBots)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MatchHistoryRecord() when $default != null:
return $default(_that.id,_that.tableId,_that.matchId,_that.matchNumber,_that.endReason,_that.players,_that.finishedAt,_that.withBots);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String tableId,  String matchId,  int matchNumber,  String endReason,  List<MatchHistoryPlayerSummary> players,  DateTime finishedAt,  bool withBots)  $default,) {final _that = this;
switch (_that) {
case _MatchHistoryRecord():
return $default(_that.id,_that.tableId,_that.matchId,_that.matchNumber,_that.endReason,_that.players,_that.finishedAt,_that.withBots);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String tableId,  String matchId,  int matchNumber,  String endReason,  List<MatchHistoryPlayerSummary> players,  DateTime finishedAt,  bool withBots)?  $default,) {final _that = this;
switch (_that) {
case _MatchHistoryRecord() when $default != null:
return $default(_that.id,_that.tableId,_that.matchId,_that.matchNumber,_that.endReason,_that.players,_that.finishedAt,_that.withBots);case _:
  return null;

}
}

}

/// @nodoc


class _MatchHistoryRecord extends MatchHistoryRecord {
  const _MatchHistoryRecord({required this.id, required this.tableId, required this.matchId, required this.matchNumber, required this.endReason, required  List<MatchHistoryPlayerSummary> players, required this.finishedAt, this.withBots = false}): _players = players,super._();
  

@override final  String id;
@override final  String tableId;
@override final  String matchId;
@override final  int matchNumber;
@override final  String endReason;
 final  List<MatchHistoryPlayerSummary> _players;
@override List<MatchHistoryPlayerSummary> get players {
  if (_players is EqualUnmodifiableListView) return _players;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_players);
}

@override final  DateTime finishedAt;
/// True when at least one bot played: the match skips the rating.
@override@JsonKey() final  bool withBots;

/// Create a copy of MatchHistoryRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MatchHistoryRecordCopyWith<_MatchHistoryRecord> get copyWith => __$MatchHistoryRecordCopyWithImpl<_MatchHistoryRecord>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MatchHistoryRecord&&(identical(other.id, id) || other.id == id)&&(identical(other.tableId, tableId) || other.tableId == tableId)&&(identical(other.matchId, matchId) || other.matchId == matchId)&&(identical(other.matchNumber, matchNumber) || other.matchNumber == matchNumber)&&(identical(other.endReason, endReason) || other.endReason == endReason)&&const DeepCollectionEquality().equals(other.players, _players)&&(identical(other.finishedAt, finishedAt) || other.finishedAt == finishedAt)&&(identical(other.withBots, withBots) || other.withBots == withBots));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,tableId,matchId,matchNumber,endReason,const DeepCollectionEquality().hash(_players),finishedAt,withBots);
}

@override
String toString() {
    return 'MatchHistoryRecord(id: $id, tableId: $tableId, matchId: $matchId, matchNumber: $matchNumber, endReason: $endReason, players: $players, finishedAt: $finishedAt, withBots: $withBots)';
}


}

/// @nodoc
abstract mixin class _$MatchHistoryRecordCopyWith<$Res> implements $MatchHistoryRecordCopyWith<$Res> {
  factory _$MatchHistoryRecordCopyWith(_MatchHistoryRecord value, $Res Function(_MatchHistoryRecord) _then) = __$MatchHistoryRecordCopyWithImpl;
@override @useResult
$Res call({
 String id, String tableId, String matchId, int matchNumber, String endReason, List<MatchHistoryPlayerSummary> players, DateTime finishedAt, bool withBots
});




}
/// @nodoc
class __$MatchHistoryRecordCopyWithImpl<$Res>
    implements _$MatchHistoryRecordCopyWith<$Res> {
  __$MatchHistoryRecordCopyWithImpl(this._self, this._then);

  final _MatchHistoryRecord _self;
  final $Res Function(_MatchHistoryRecord) _then;

/// Create a copy of MatchHistoryRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? tableId = null,Object? matchId = null,Object? matchNumber = null,Object? endReason = null,Object? players = null,Object? finishedAt = null,Object? withBots = null,}) {
  return _then(_MatchHistoryRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,matchNumber: null == matchNumber ? _self.matchNumber : matchNumber // ignore: cast_nullable_to_non_nullable
as int,endReason: null == endReason ? _self.endReason : endReason // ignore: cast_nullable_to_non_nullable
as String,players: null == players ? _self._players : players // ignore: cast_nullable_to_non_nullable
as List<MatchHistoryPlayerSummary>,finishedAt: null == finishedAt ? _self.finishedAt : finishedAt // ignore: cast_nullable_to_non_nullable
as DateTime,withBots: null == withBots ? _self.withBots : withBots // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
