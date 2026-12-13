import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
  ruleErrorToBackendError,
} from "../../../_shared/errors/result.ts";
import {
  type TurnEvent,
  withBotRoundContinueConfirmations,
  withRoundContinueDeadline,
} from "../../../_shared/game_rules/index.ts";
import {
  buildPersistedPublicState,
  type MultiplayerPlayerView,
  type PersistedMatchPrivateState,
  ROUND_CONTINUE_TIMEOUT_SECONDS,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import type { GameRepository } from "../repositories/game_repository.ts";
import type {
  ActiveSeatedPlayer,
  GameMoveCommand,
  MatchAggregate,
  MatchCommandType,
} from "./match.ts";
import {
  buildCommandPayload,
  buildFinishMetadata,
  buildPostMoveBroadcasts,
  executeRulesCommand,
} from "./move_helpers.ts";

export interface CommitRulesMoveParams {
  readonly repository: GameRepository;
  readonly broadcaster: RealtimeBroadcaster;
  readonly now: Date;
  readonly context: MatchAggregate;
  /** Seat whose command is applied (human caller or server bot). */
  readonly actorSeatIndex: number;
  /** Human actor UID, or `null` for a bot move (`match_moves.actor_is_bot`). */
  readonly actorUserId: string | null;
  /** Human whose refreshed view is returned (the HTTP caller). */
  readonly viewer: ActiveSeatedPlayer;
  readonly moveId: string;
  readonly command: GameMoveCommand;
}

export type CommitRulesMoveOutcome =
  | {
    readonly kind: "committed";
    readonly stateVersion: number;
    readonly events: readonly TurnEvent[];
    readonly viewerView: MultiplayerPlayerView;
  }
  | { readonly kind: "duplicate_move" }
  | { readonly kind: "conflict"; readonly currentStatus: string | null };

/**
 * Shared authoritative move pipeline for human and bot moves: runs the pure
 * rules engine with the per-version seed, stamps a freshly opened Continue
 * gate (AFK deadline + bot seats pre-confirmed), commits through the
 * row-locked `commit_match_move` RPC (`state_version` OCC) and publishes
 * `turn_resolved` / `match_ended` / per-seat `player_state_synced`.
 */
export async function commitRulesMove(
  params: CommitRulesMoveParams,
): Promise<Result<CommitRulesMoveOutcome, BackendError>> {
  const { context } = params;
  const { match } = context;

  const ruleRes = executeRulesCommand(
    context.privateState.session,
    params.actorSeatIndex,
    params.command,
    (context.privateState.rngSeed + match.stateVersion) >>> 0,
  );
  if (!ruleRes.ok) {
    return err(ruleErrorToBackendError(ruleRes.code, ruleRes.message));
  }

  const { events } = ruleRes.value;
  // A round that ended without ending the match waits for Continue
  // confirmations; stamp the AFK deadline and confirm bot seats up front.
  const nextSession = ruleRes.value.session.match?.roundContinue
    ? withBotRoundContinueConfirmations(
      withRoundContinueDeadline(
        ruleRes.value.session,
        new Date(
          params.now.getTime() + ROUND_CONTINUE_TIMEOUT_SECONDS * 1000,
        ).toISOString(),
      ),
    )
    : ruleRes.value.session;
  const nextMatch = nextSession.match;
  if (!nextMatch) {
    return err(
      backendError(
        "INTERNAL_ERROR",
        "Rules engine returned session without active match.",
      ),
    );
  }

  const nextMatchStatus = nextMatch.status === "finished"
    ? "finished"
    : "in_progress";
  const nextPrivateState: PersistedMatchPrivateState = {
    ...context.privateState,
    session: nextSession,
  };

  const finishRes = nextMatchStatus === "finished"
    ? buildFinishMetadata(nextSession, events)
    : ok(null);
  if (!finishRes.ok) return finishRes;
  const finishMeta = finishRes.value;

  const commandType: MatchCommandType = params.command.type;
  const commitRes = await params.repository.commitMove({
    matchId: match.matchId,
    tableId: match.tableId,
    expectedVersion: match.stateVersion,
    moveId: params.moveId,
    actorUserId: params.actorUserId,
    actorSeatIndex: params.actorSeatIndex,
    commandType,
    commandPayload: buildCommandPayload(params.command),
    resultEvents: events,
    nextPublicState: buildPersistedPublicState(nextSession),
    nextPrivateState,
    nextMatchStatus,
    winnerSeatIndex: nextMatch.winnerSeatIndex,
    ...(finishMeta
      ? {
        updatedTableLosses: finishMeta.updatedTableLosses,
        historyParticipantIds: finishMeta.historyParticipantIds,
        historySummary: finishMeta.historySummary,
      }
      : {}),
  });
  if (!commitRes.ok) return commitRes;
  if (commitRes.value.kind === "duplicate_move") {
    return ok({ kind: "duplicate_move" });
  }
  if (commitRes.value.kind === "conflict") {
    return ok({
      kind: "conflict",
      currentStatus: commitRes.value.currentStatus,
    });
  }

  const nextVersion = commitRes.value.stateVersion;
  const broadcastRes = buildPostMoveBroadcasts({
    context,
    actorSeatIndex: params.actorSeatIndex,
    viewer: params.viewer,
    moveId: params.moveId,
    nextVersion,
    nextMatchStatus,
    nextSession,
    nextPrivateState,
    events,
    matchEndedEvent: finishMeta?.matchEndedEvent ?? null,
  });
  if (!broadcastRes.ok) return broadcastRes;
  await params.broadcaster.publishBatch(broadcastRes.value.messages);

  return ok({
    kind: "committed",
    stateVersion: nextVersion,
    events,
    viewerView: broadcastRes.value.callerView,
  });
}
