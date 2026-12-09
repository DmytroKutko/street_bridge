import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/draft_turn_state.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Parameters for computing local 0ms legal card hints and commit readiness.
final class ComputeDraftTurnParams extends Equatable {
  const ComputeDraftTurnParams({
    required this.playerView,
    required this.selectedCards,
  });

  final MultiplayerPlayerView playerView;
  final List<PlayingCard> selectedCards;

  @override
  List<Object?> get props => [playerView, selectedCards];
}

/// Synchronously evaluates legal next cards and commit readiness via `domain/rules/`.
abstract interface class ComputeDraftTurnUseCase
    implements SyncUseCase<DraftTurnState, ComputeDraftTurnParams>;

@LazySingleton(as: ComputeDraftTurnUseCase)
final class ComputeDraftTurnUseCaseImpl implements ComputeDraftTurnUseCase {
  const ComputeDraftTurnUseCaseImpl();

  @override
  Either<Failure, DraftTurnState> call(ComputeDraftTurnParams params) {
    final mpView = params.playerView;
    final view = mpView.view;
    final activeSuit = view.activeSuit;
    final topRank = view.topRank;
    final seatCount = view.players.length;

    if (!mpView.isMyTurn ||
        activeSuit == null ||
        topRank == null ||
        seatCount < 2 ||
        seatCount > 4) {
      return const Right<Failure, DraftTurnState>(DraftTurnState());
    }

    final selected = List<PlayingCard>.unmodifiable(params.selectedCards);
    final selectableList = getSelectableNextCardsForView(
      seatCount: seatCount,
      activeSuit: activeSuit,
      topRank: topRank,
      consecutiveSameRankCount: view.consecutiveSameRankCount,
      hand: view.hand,
      draftCards: selected,
      uncoveredSixPending: view.uncoveredSixPending,
    );

    final endsWithJack =
        selected.isNotEmpty && selected.last.rank == CardRank.jack;
    final emptiesHand =
        selected.isNotEmpty && selected.length == view.hand.length;
    // Pass a placeholder suit when ending on a Jack so the pure validator verifies
    // sequence legality & uncovered-6 invariants while flagging suit selection.
    final canCommit =
        selected.isNotEmpty &&
        canCommitTurnForView(
          seatCount: seatCount,
          activeSuit: activeSuit,
          topRank: topRank,
          consecutiveSameRankCount: view.consecutiveSameRankCount,
          hand: view.hand,
          draftCards: selected,
          declaredSuit: endsWithJack ? selected.last.suit : null,
          uncoveredSixPending: view.uncoveredSixPending,
        );

    // Finishing a round on a Jack (emptying the hand) needs no manual suit
    // selection; the round ends immediately with the Jack negative-point bonus.
    return Right<Failure, DraftTurnState>(
      DraftTurnState(
        selectedCards: selected,
        selectableNextCards: Set<PlayingCard>.unmodifiable(selectableList),
        canCommit: canCommit,
        requiresSuitSelection: canCommit && endsWithJack && !emptiesHand,
      ),
    );
  }
}
