# Skill: Git Workflow

This skill defines the branching model, commit conventions, Pull Request flow, and tagging rules for **Street Bridge**.

## 1. Branch Structure

| Branch / Prefix | Purpose |
| --- | --- |
| `main` | Stable milestone releases only. Never commit directly to `main`. |
| `develop` | Primary integration branch. All working branches start from and merge into `develop`. Never commit directly to `develop`. |
| `feature/<name>` | All stages, features, infrastructure, documentation, design, and test work (e.g., `feature/02-ai-skills-and-docs`). |
| `bug/<name>` | Bug fixes (e.g., `bug/fix-lobby-reconnect`). |
| `release/vX.Y.Z` | Release candidate cut from `develop`; only bumps the version and merges into `main` (see §5). |

## 2. Pull Request Workflow

1. Check the current branch (`git branch --show-current`) before making any changes.
2. Start every new task or stage by creating a branch from the latest `develop`:
   ```bash
   git checkout develop
   git pull origin develop
   git checkout -b feature/<stage-or-task-name>
   ```
3. Push the working branch to `origin` and open a **Pull Request into `develop`** on GitHub.
   * When asked to create a Pull Request, create the PR directly, assign **`DmytroKutko`** (`--assignee @me`) as the **assignee**, share the direct link to the created PR for file review, and leave it open for the user to review and merge (never auto-merge unless explicitly asked).
   * After opening or pushing to a PR, watch GitHub Actions checks (`gh pr checks <pr> --watch --interval 5`) until completion; report green checks, or inspect failed logs (`gh run view <run_id> --log-failed`), explain the exact error, and ask the user whether to apply the fix.
   * Keep PR descriptions concise and focused strictly on the concrete changes and technical verifications for that branch (do not add boilerplate workflow or language checklists).
4. **Preserve stage branches:** Do **not** delete stage branches (`feature/01-*`, `feature/02-*`, etc.) after merging the Pull Request so milestone history stays visible in the repository.
5. **Version bump in every PR:** Every PR bumps `pubspec.yaml` `version` per §4 (Versioning) as part of the PR itself; the `Version Bump` CI check fails otherwise.
6. **Releases to `main`:** Only `release/vX.Y.Z` branches merge into `main` (§5), followed by a `main → develop` back-merge. Every push to `main` releases prod via `.github/workflows/deploy-web.yml`, **backend first, then web**: the `backend` job links the prod Supabase project (CLI `3.6.0`), fails if `REALTIME_JWT_SECRET` is missing from `supabase secrets list`, runs `supabase db push --remote --skip-vault`, deploys all Edge Functions (`--no-verify-jwt --use-api`) and smoke-checks `POST /functions/v1/profiles/realtime-token` with a throwaway anonymous Firebase user (expects `200`; `404` = stale function, `500` = signing secret missing; the user is deleted again). Only then does `build` (`needs: backend`) build and deploy the web app to GitHub Pages.
   * **Required repository secrets:** `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `SUPABASE_PROJECT_REF`, plus the existing `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `FIREBASE_WEB_API_KEY` (and the Firebase web build secrets). If any is missing the `backend` job fails and the web build does not run (fail closed: the client never ships ahead of the backend).
   * **Release preflight:** every PR into `main` runs the CI job `Release Preflight — Supabase Backend Deploy` (`ci.yml`). It fails the release PR **before merge** when a deploy secret or the prod `REALTIME_JWT_SECRET` is missing, links the prod project and prints the migrations the release will apply (`supabase db push --dry-run`, no prod change). A red preflight means the release would not update Supabase: fix the secrets first, never merge around it.
   * **Edge Function secrets** (e.g. `REALTIME_JWT_SECRET`) are not set by CI; the owner sets them manually with `npx --yes supabase secrets set`. Prod changes and GitHub secrets are touched only with the owner's explicit permission.

## 3. Conventional Commits

Write all commit messages in the imperative mood:

* `feat: <summary>` — New user-facing or architectural functionality
* `fix: <summary>` — Bug fix
* `docs: <summary>` — Documentation, README, or skill updates
* `chore: <summary>` — Tooling, configuration, scripts, repository setup
* `refactor: <summary>` — Code restructuring without changing behavior
* `test: <summary>` — Adding or updating tests
* `design: <summary>` — Design system or Penpot design reference updates

Examples:
* `chore: initialize Street Bridge Flutter project`
* `docs: add AGENTS.md and base skills scaffold`
* `feat: add nickname entry screen and local persistence`

## 4. Versioning (`pubspec.yaml` `version: X.Y.Z+N`)

| PR target | Required change | Example |
| --- | --- | --- |
| PR into `develop` (`feature/*`, `bug/*`) | Build number `N` **+1** over `develop`; `X.Y.Z` unchanged | `1.0.0+7 → 1.0.0+8` |
| Release PR `release/vX.Y.Z → main` | Patch `Z` **+1** only; `N` stays as on `develop` (a release changes the app version, not the build counter). `X.Y.Z` strictly greater than `main`, `N` not lower | `develop 1.0.1+8` → `1.0.2+8` |
| Back-merge PR `main → develop` | No extra change: brings the released `X.Y.Z` into `develop` with the same `N` | `develop` becomes `1.0.2+8` |

* `N` is the store build number: it **never resets** and never decreases; it grows by 1 with every feature/bug PR into `develop` and is carried unchanged through the release (patch/minor/major bumps keep counting from the previous `N`).
* The version bump is an ordinary change inside the PR (e.g. a commit `chore: bump version to 1.0.0+8`). No bot commits, no direct commits to `develop`/`main`.
* Before opening (and again before merging) a PR, read the target's current version: `git fetch origin develop && git show origin/develop:pubspec.yaml | grep '^version:'`, then set `N = base N + 1`.
* **Parallel PR collision:** if another PR merged first with the same `N`, rebase onto `origin/develop`, resolve the `pubspec.yaml` conflict by taking the new base version and bumping `N` again, re-run the gate, and push with `--force-with-lease`.
* CI enforces the rule: job `Version Bump` in `.github/workflows/ci.yml` runs `./scripts/check-version-bump.sh <base-branch>` (run it locally the same way after `git fetch origin <base-branch>`).
* The app shows the version as `v<X.Y.Z> (<N>)` (Main Menu footer `menu_app_version`, Options `options_app_version`).

## 5. Release Flow (`release/vX.Y.Z → main`, then back-merge)

Develop `X.Y.Z+N` is released as `X.Y.(Z+1)+N`. Avoid merging into `develop` while a release PR is open (release freeze) so the back-merge stays conflict-free.

**Release checklist:** before releasing, make sure every Edge Function secret the release needs exists in prod (`npx --yes supabase secrets list`; missing ones are added by the owner with `npx --yes supabase secrets set`, e.g. `REALTIME_JWT_SECRET`) and that the deploy repository secrets of §2 item 6 are present. Prod changes and GitHub secrets only with the owner's explicit permission.

1. **Release candidate:** from fresh `develop` create `release/vX.Y.(Z+1)`; change only `pubspec.yaml` to `X.Y.(Z+1)+N` (commit `chore: bump version to X.Y.(Z+1)+N`); run `./scripts/check-version-bump.sh main` after `git fetch origin main`.
2. **Release PR into `main`:** `gh pr create --base main --title "release: vX.Y.(Z+1)" --assignee @me`, body = concise changelog of the PRs merged since the previous release (`git log --oneline --merges origin/main..origin/develop`). Watch CI — including the green `Release Preflight` check, which lists the migrations prod will receive — and leave it for the owner to merge with a **merge commit** (not squash) so `develop` and `main` share history.
3. **Verify deployment:** after the merge, watch `Deploy Web (GitHub Pages)` (`gh run list --workflow deploy-web.yml --branch main --limit 1`, then `gh run watch <id>`) until both the `Deploy Supabase backend (prod)` job and the web `build` / `deploy` jobs are green; a failed `backend` job means nothing was released to Pages (inspect with `gh run view <id> --log-failed`, fix, and re-run). Then open `https://dmytrokutko.github.io/street_bridge/` (smoke case `SMK-22`).
4. **Tag (ask the owner first):** annotated tag on the merged `main` commit, then push it:
   ```bash
   git fetch origin main
   git tag -a vX.Y.Z origin/main -m "vX.Y.Z: <one-line summary>"
   git push origin vX.Y.Z
   ```
5. **Back-merge `main → develop`:** `gh pr create --base develop --head main --title "chore: back-merge vX.Y.Z into develop" --assignee @me`; the owner merges it with a merge commit. If `develop` moved on during the release (pubspec conflict or `Version Bump` failure), instead branch `release/vX.Y.Z-sync` from `develop`, `git merge origin/main`, set `pubspec.yaml` to the released `X.Y.Z` with `N` = `develop`'s current `N`, and open that PR into `develop`.

Historical milestone tags (`v0.1-design`, `v0.2-architecture`, `v0.3-playable-mvp`) stay as they are; from `v1.0.1` on, tags follow `vX.Y.Z`.

## 6. Pre-Push Safety Check

Before committing or pushing, always verify `git status --short` to ensure no secrets (`.env*`, credentials, API keys) or unintended local files are staged.
