// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'draft_turn_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DraftTurnState {

 List<PlayingCard> get selectedCards; Set<PlayingCard> get selectableNextCards; bool get canCommit; bool get requiresSuitSelection;
/// Create a copy of DraftTurnState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DraftTurnStateCopyWith<DraftTurnState> get copyWith => _$DraftTurnStateCopyWithImpl<DraftTurnState>(this as DraftTurnState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DraftTurnState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DraftTurnState&&const DeepCollectionEquality().equals(other.selectedCards, _this.selectedCards)&&const DeepCollectionEquality().equals(other.selectableNextCards, _this.selectableNextCards)&&(identical(other.canCommit, _this.canCommit) || other.canCommit == _this.canCommit)&&(identical(other.requiresSuitSelection, _this.requiresSuitSelection) || other.requiresSuitSelection == _this.requiresSuitSelection));
}


@override
int get hashCode {
  final _this = this as DraftTurnState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.selectedCards),const DeepCollectionEquality().hash(_this.selectableNextCards),_this.canCommit,_this.requiresSuitSelection);
}

@override
String toString() {
  final _this = this as DraftTurnState;
  return 'DraftTurnState(selectedCards: ${_this.selectedCards}, selectableNextCards: ${_this.selectableNextCards}, canCommit: ${_this.canCommit}, requiresSuitSelection: ${_this.requiresSuitSelection})';
}


}

/// @nodoc
abstract mixin class $DraftTurnStateCopyWith<$Res>  {
  factory $DraftTurnStateCopyWith(DraftTurnState value, $Res Function(DraftTurnState) _then) = _$DraftTurnStateCopyWithImpl;
@useResult
$Res call({
 List<PlayingCard> selectedCards, Set<PlayingCard> selectableNextCards, bool canCommit, bool requiresSuitSelection
});




}
/// @nodoc
class _$DraftTurnStateCopyWithImpl<$Res>
    implements $DraftTurnStateCopyWith<$Res> {
  _$DraftTurnStateCopyWithImpl(this._self, this._then);

  final DraftTurnState _self;
  final $Res Function(DraftTurnState) _then;

/// Create a copy of DraftTurnState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? selectedCards = null,Object? selectableNextCards = null,Object? canCommit = null,Object? requiresSuitSelection = null,}) {
  return _then(DraftTurnState(
selectedCards: null == selectedCards ? _self.selectedCards : selectedCards // ignore: cast_nullable_to_non_nullable
as List<PlayingCard>,selectableNextCards: null == selectableNextCards ? _self.selectableNextCards : selectableNextCards // ignore: cast_nullable_to_non_nullable
as Set<PlayingCard>,canCommit: null == canCommit ? _self.canCommit : canCommit // ignore: cast_nullable_to_non_nullable
as bool,requiresSuitSelection: null == requiresSuitSelection ? _self.requiresSuitSelection : requiresSuitSelection // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [DraftTurnState].
extension DraftTurnStatePatterns on DraftTurnState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DraftTurnState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DraftTurnState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DraftTurnState value)  $default,){
final _that = this;
switch (_that) {
case _DraftTurnState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DraftTurnState value)?  $default,){
final _that = this;
switch (_that) {
case _DraftTurnState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<PlayingCard> selectedCards,  Set<PlayingCard> selectableNextCards,  bool canCommit,  bool requiresSuitSelection)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DraftTurnState() when $default != null:
return $default(_that.selectedCards,_that.selectableNextCards,_that.canCommit,_that.requiresSuitSelection);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<PlayingCard> selectedCards,  Set<PlayingCard> selectableNextCards,  bool canCommit,  bool requiresSuitSelection)  $default,) {final _that = this;
switch (_that) {
case _DraftTurnState():
return $default(_that.selectedCards,_that.selectableNextCards,_that.canCommit,_that.requiresSuitSelection);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<PlayingCard> selectedCards,  Set<PlayingCard> selectableNextCards,  bool canCommit,  bool requiresSuitSelection)?  $default,) {final _that = this;
switch (_that) {
case _DraftTurnState() when $default != null:
return $default(_that.selectedCards,_that.selectableNextCards,_that.canCommit,_that.requiresSuitSelection);case _:
  return null;

}
}

}

/// @nodoc


class _DraftTurnState extends DraftTurnState {
  const _DraftTurnState({ List<PlayingCard> selectedCards = const <PlayingCard>[],  Set<PlayingCard> selectableNextCards = const <PlayingCard>{}, this.canCommit = false, this.requiresSuitSelection = false}): _selectedCards = selectedCards,_selectableNextCards = selectableNextCards,super._();
  

 final  List<PlayingCard> _selectedCards;
@override@JsonKey() List<PlayingCard> get selectedCards {
  if (_selectedCards is EqualUnmodifiableListView) return _selectedCards;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_selectedCards);
}

 final  Set<PlayingCard> _selectableNextCards;
@override@JsonKey() Set<PlayingCard> get selectableNextCards {
  if (_selectableNextCards is EqualUnmodifiableSetView) return _selectableNextCards;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_selectableNextCards);
}

@override@JsonKey() final  bool canCommit;
@override@JsonKey() final  bool requiresSuitSelection;

/// Create a copy of DraftTurnState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DraftTurnStateCopyWith<_DraftTurnState> get copyWith => __$DraftTurnStateCopyWithImpl<_DraftTurnState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DraftTurnState&&const DeepCollectionEquality().equals(other.selectedCards, _selectedCards)&&const DeepCollectionEquality().equals(other.selectableNextCards, _selectableNextCards)&&(identical(other.canCommit, canCommit) || other.canCommit == canCommit)&&(identical(other.requiresSuitSelection, requiresSuitSelection) || other.requiresSuitSelection == requiresSuitSelection));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_selectedCards),const DeepCollectionEquality().hash(_selectableNextCards),canCommit,requiresSuitSelection);
}

@override
String toString() {
    return 'DraftTurnState(selectedCards: $selectedCards, selectableNextCards: $selectableNextCards, canCommit: $canCommit, requiresSuitSelection: $requiresSuitSelection)';
}


}

/// @nodoc
abstract mixin class _$DraftTurnStateCopyWith<$Res> implements $DraftTurnStateCopyWith<$Res> {
  factory _$DraftTurnStateCopyWith(_DraftTurnState value, $Res Function(_DraftTurnState) _then) = __$DraftTurnStateCopyWithImpl;
@override @useResult
$Res call({
 List<PlayingCard> selectedCards, Set<PlayingCard> selectableNextCards, bool canCommit, bool requiresSuitSelection
});




}
/// @nodoc
class __$DraftTurnStateCopyWithImpl<$Res>
    implements _$DraftTurnStateCopyWith<$Res> {
  __$DraftTurnStateCopyWithImpl(this._self, this._then);

  final _DraftTurnState _self;
  final $Res Function(_DraftTurnState) _then;

/// Create a copy of DraftTurnState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? selectedCards = null,Object? selectableNextCards = null,Object? canCommit = null,Object? requiresSuitSelection = null,}) {
  return _then(_DraftTurnState(
selectedCards: null == selectedCards ? _self._selectedCards : selectedCards // ignore: cast_nullable_to_non_nullable
as List<PlayingCard>,selectableNextCards: null == selectableNextCards ? _self._selectableNextCards : selectableNextCards // ignore: cast_nullable_to_non_nullable
as Set<PlayingCard>,canCommit: null == canCommit ? _self.canCommit : canCommit // ignore: cast_nullable_to_non_nullable
as bool,requiresSuitSelection: null == requiresSuitSelection ? _self.requiresSuitSelection : requiresSuitSelection // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
