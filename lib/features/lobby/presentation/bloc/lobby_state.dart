import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

part 'lobby_state.freezed.dart';

/// Lifecycle status of the table lobby overlay managed by `LobbyBloc`.
enum LobbyStatus { initial, loading, ready, starting, closed, failure }

/// Single immutable state class for `LobbyBloc`.
@freezed
abstract class LobbyState with _$LobbyState {
  const factory LobbyState({
    @Default(LobbyStatus.initial) LobbyStatus status,
    TableLobby? lobby,
    String? currentUserId,
    @Default('') String searchDigits,
    @Default(<PlayerSearchResult>[]) List<PlayerSearchResult> searchResults,
    @Default(false) bool isSearching,
    @Default(false) bool isPickerOpen,
    @Default(false) bool isSubmittingAction,
    String? startedMatchId,
    String? closedReason,
    @Default(false) bool wasKicked,
    String? declinedByDisplayName,

    /// True after the first bot ever was added on this device, until the
    /// one-time "Playing with bots" notice is dismissed.
    @Default(false) bool showBotsNotice,
    Failure? failure,
  }) = _LobbyState;
  const LobbyState._();

  /// True when the local signed-in player owns seat 0 (table host).
  bool get isHost =>
      lobby != null &&
      currentUserId != null &&
      lobby!.hostUserId == currentUserId;

  /// Match in progress at this table, if any.
  String? get runningMatchId => lobby?.status == TableStatus.playing
      ? startedMatchId ?? lobby?.activeMatchId
      : null;
}
