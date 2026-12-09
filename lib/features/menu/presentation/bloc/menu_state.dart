import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';

part 'menu_state.freezed.dart';

/// Lifecycle states for the Main Menu screen managed by `MenuBloc`.
enum MenuStatus { initial, ready, busy, signedOut }

/// Single immutable state class emitted by `MenuBloc`.
@freezed
abstract class MenuState with _$MenuState {
  const factory MenuState({
    @Default(MenuStatus.initial) MenuStatus status,
    @Default('Guest_----') String displayName,
    @Default(MenuConnectionStatus.reconnecting)
    MenuConnectionStatus connectionStatus,
    @Default('v1.0.0') String appVersion,
    TableLobby? activeTable,
    ActiveMatchSummary? activeMatch,
    TableInvite? incomingInvite,
    String? navigateToTableId,
    @Default(false) bool isOptionsOpen,
    String? toastMessage,
    Failure? failure,
  }) = _MenuState;

  const MenuState._();

  /// True when an active or paused match can be resumed from the Main Menu.
  bool get hasReconnectableMatch => activeMatch?.canReconnect ?? false;

  /// `Create Table` is enabled only when idle, online/connecting, and not
  /// holding a reconnectable match.
  bool get canCreateTable =>
      status == MenuStatus.ready &&
      connectionStatus != MenuConnectionStatus.offline &&
      !hasReconnectableMatch;
}
