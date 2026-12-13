import "@supabase/functions-js/edge-runtime.d.ts";
import { withSupabase } from "@supabase/server";
import { loadBackendEnv } from "../_shared/config/env.ts";
import { preflightResponse } from "../_shared/http/cors.ts";
import { normalizeFunctionRequest } from "../_shared/http/hono_app.ts";
import { errorJson } from "../_shared/http/response.ts";
import { HttpRealtimeBroadcaster } from "../_shared/realtime/broadcaster.ts";
import { createAdminClient } from "../_shared/supabase/clients.ts";
import { SupabaseGameRepository } from "./data/repositories/supabase_game_repository.ts";
import { AbortMatchUseCaseImpl } from "./domain/usecases/abort_match_use_case.ts";
import { ContinueRoundUseCaseImpl } from "./domain/usecases/continue_round_use_case.ts";
import { GetMatchStateUseCaseImpl } from "./domain/usecases/get_match_state_use_case.ts";
import { PauseMatchUseCaseImpl } from "./domain/usecases/pause_match_use_case.ts";
import { PlayBotMoveUseCaseImpl } from "./domain/usecases/play_bot_move_use_case.ts";
import { ResumeMatchUseCaseImpl } from "./domain/usecases/resume_match_use_case.ts";
import { SubmitMoveUseCaseImpl } from "./domain/usecases/submit_move_use_case.ts";
import { createGameApp } from "./transport/app.ts";

const authenticatedHandler = withSupabase(
  { auth: ["publishable", "secret"] },
  async (req) => {
    const envRes = loadBackendEnv();
    if (!envRes.ok) {
      return errorJson(envRes.error);
    }

    const env = envRes.value;
    const adminClient = createAdminClient(env);
    const repository = new SupabaseGameRepository(adminClient);
    const broadcaster = new HttpRealtimeBroadcaster({
      supabaseUrl: env.supabaseUrl,
      serviceKey: env.supabaseServiceRoleKey,
    });

    const continueRoundUseCase = new ContinueRoundUseCaseImpl(
      repository,
      broadcaster,
    );
    const app = createGameApp({
      authOptions: { firebaseProjectId: env.firebaseProjectId },
      getMatchStateUseCase: new GetMatchStateUseCaseImpl(
        repository,
        continueRoundUseCase,
      ),
      submitMoveUseCase: new SubmitMoveUseCaseImpl(repository, broadcaster),
      pauseMatchUseCase: new PauseMatchUseCaseImpl(repository, broadcaster),
      resumeMatchUseCase: new ResumeMatchUseCaseImpl(repository, broadcaster),
      abortMatchUseCase: new AbortMatchUseCaseImpl(repository, broadcaster),
      continueRoundUseCase,
      playBotMoveUseCase: new PlayBotMoveUseCaseImpl(repository, broadcaster),
    });

    return await app.fetch(normalizeFunctionRequest(req, "game"));
  },
);

export default {
  fetch(req: Request): Promise<Response> | Response {
    // Handle browser CORS preflight before API key validation.
    if (req.method === "OPTIONS") {
      return preflightResponse();
    }
    return authenticatedHandler(req);
  },
};
