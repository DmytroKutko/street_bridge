# Skill: Git Workflow

This skill defines the branching model, commit conventions, Pull Request flow, and tagging rules for **Street Bridge**.

## 1. Branch Structure

| Branch / Prefix | Purpose |
| --- | --- |
| `main` | Stable milestone releases only. Never commit directly to `main`. |
| `develop` | Primary integration branch. All working branches start from and merge into `develop`. Never commit directly to `develop`. |
| `feature/<name>` | All stages, features, infrastructure, documentation, design, and test work (e.g., `feature/02-ai-skills-and-docs`). |
| `bug/<name>` | Bug fixes (e.g., `bug/fix-lobby-reconnect`). |
| `release/vX.Y.Z` | Release candidate cut from the latest `develop` **without own commits**; merges into `main` (see §5). |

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
6. **Releases to `main`:** Only `release/vX.Y.Z` branches merge into `main` (§5); there is no `main → develop` back-merge. Every push to `main` releases prod via `.github/workflows/deploy-web.yml`, **backend first, then web**: the `backend` job links the prod Supabase project (CLI `3.6.0`), fails if `REALTIME_JWT_SECRET` is missing from `supabase secrets list`, runs `supabase db push --remote --skip-vault`, deploys all Edge Functions (`--no-verify-jwt --use-api`) and smoke-checks `POST /functions/v1/profiles/realtime-token` with a throwaway anonymous Firebase user (expects `200`; `404` = stale function, `500` = signing secret missing; the user is deleted again). Only then does `build` (`needs: backend`) build and deploy the web app to GitHub Pages, while `android` → `publish-apk` (also `needs: backend`) release the APK (item 7). A failed APK job does not block Pages, and the other way round.
   * **Required repository secrets:** `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `SUPABASE_PROJECT_REF`, plus the existing `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `FIREBASE_WEB_API_KEY` (and the Firebase web build secrets). If any is missing the `backend` job fails and the web build does not run (fail closed: the client never ships ahead of the backend).
   * **Release preflight:** every PR into `main` runs the CI job `Release Preflight — Supabase Backend Deploy` (`ci.yml`). It fails the release PR **before merge** when a deploy secret or the prod `REALTIME_JWT_SECRET` is missing, links the prod project and prints the migrations the release will apply (`supabase db push --dry-run`, no prod change). A red preflight means the release would not update Supabase: fix the secrets first, never merge around it. It also checks the Android secrets of item 7.
   * **Edge Function secrets** (e.g. `REALTIME_JWT_SECRET`) are not set by CI; the owner sets them manually with `npx --yes supabase secrets set`. Prod changes and GitHub secrets are touched only with the owner's explicit permission.
7. **Android APK:** merges into both long-lived branches publish a signed prod APK (`lib/main_prod.dart`, universal: arm64, arm32, x86_64) as a GitHub Releases asset. The APK is never committed to git.

   | Merge into | Workflow | Result | README link (never changes) |
   | --- | --- | --- | --- |
   | `develop` | `android-test-build.yml` | Deletes and recreates the single pre-release `test-build`; a pre-release can never become "latest" | `releases/download/test-build/street-bridge-test.apk` |
   | `main` | `deploy-web.yml`, jobs `android` → `publish-apk`, only after `backend` | Release and tag `vX.Y.Z` with `street-bridge-vX.Y.Z.apk` and an identical `street-bridge.apk` | `releases/latest/download/street-bridge.apk` |

   * **Build:** both call the reusable `build-android.yml`, which runs `./scripts/build-release-apk.sh`. The script fails when a value is missing or the finished APK is signed with the debug key, so a debug-signed APK is never published. `./scripts/publish-apk.sh` then creates the release.
   * **Required repository secrets:** `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID`, `GOOGLE_SERVER_CLIENT_ID`, plus the `SUPABASE_*` / `FIREBASE_*` client values of the web build. `google-services.json` is generated from them during the build.
   * **Release key:** one permanent PKCS12 keystore, alias `street-bridge`, created and backed up by the owner. Never replace it: Android refuses an update signed with another key, so every player would have to uninstall the game. Its SHA-1 and SHA-256 must be registered in Firebase for Google sign-in. Agents never ask for the password or print it.
   * **PR check:** a PR that changes `android/**`, the two scripts or these workflows also compiles the release APK with the debug key and without secrets; nothing is published.
   * **`test-build` tag:** it points at `main`, not at the built commit, because `GITHUB_TOKEN` may not create a release on a commit whose workflow files differ from the default branch. The real `develop` commit and version are in the release title and notes.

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

`develop` always carries the version of the **next** release, so a release candidate is `develop` as it is and `main` never gets a change that `develop` lacks (no back-merge).

| PR target | Required change | Example (`main` = `1.0.3+9`) |
| --- | --- | --- |
| PR into `develop` (`feature/*`, `bug/*`) | Build number `N` **+1** over `develop`; `X.Y.Z` not lower than `develop` and **strictly greater than `main`** | `1.0.4+10 → 1.0.4+11` |
| First PR into `develop` after a release | Same, and it raises `X.Y.Z` to the next release (patch `Z` +1 unless a minor/major is planned), because `develop` equals `main` right after the release | `1.0.3+9 → 1.0.4+10` |
| Release PR `release/vX.Y.Z → main` | **No change:** the version equals `develop`'s; `X.Y.Z` strictly greater than `main`, `N` not lower | `release/v1.0.4` at `1.0.4+12` |

* `N` is the store build number: it **never resets** and never decreases; it grows by 1 with every feature/bug PR into `develop` and is carried unchanged through the release.
* The version bump is an ordinary change inside the PR (e.g. a commit `chore: bump version to 1.0.4+10`). No bot commits, no direct commits to `develop`/`main`.
* Before opening (and again before merging) a PR, read the current versions: `git fetch origin develop main && git show origin/develop:pubspec.yaml origin/main:pubspec.yaml | grep '^version:'`, then set `N = develop N + 1` and keep `X.Y.Z` above `main`.
* **Parallel PR collision:** if another PR merged first with the same `N`, rebase onto `origin/develop`, resolve the `pubspec.yaml` conflict by taking the new base version and bumping `N` again, re-run the gate, and push with `--force-with-lease`.
* CI enforces the rule: job `Version Bump` in `.github/workflows/ci.yml` runs `./scripts/check-version-bump.sh <base-branch>` (run it locally the same way after `git fetch origin develop main`).
* The app shows the version as `v<X.Y.Z> (<N>)` (Main Menu footer `menu_app_version`, Options `options_app_version`).

## 5. Release Flow (`develop → release/vX.Y.Z → main`)

Features and fixes merge into `develop`; a release candidate cut from `develop` merges into `main`, and that merge deploys prod (Supabase backend, then GitHub Pages and the Android APK). The release branch has **no commits of its own** (the version is already set on `develop`, §4), so nothing has to flow back from `main` to `develop`. A fix found during the release goes into `develop` as a normal `bug/*` PR; then re-cut the release branch.

**Release checklist:** before releasing, make sure every Edge Function secret the release needs exists in prod (`npx --yes supabase secrets list`; missing ones are added by the owner with `npx --yes supabase secrets set`, e.g. `REALTIME_JWT_SECRET`) and that the repository secrets of §2 items 6 and 7 are present. Prod changes and GitHub secrets only with the owner's explicit permission.

1. **Release candidate:** `git fetch origin develop main && git switch -c release/vX.Y.Z origin/develop && git push -u origin release/vX.Y.Z`, where `X.Y.Z` is `develop`'s version. Do not commit anything on it; `./scripts/check-version-bump.sh main` must pass.
2. **Release PR into `main`:** `gh pr create --base main --title "release: vX.Y.Z" --assignee @me`, body = concise changelog of the PRs merged since the previous release (`git log --oneline --merges origin/main..origin/develop`). Watch CI — including the green `Release Preflight` check, which lists the migrations prod will receive — and leave it for the owner to merge with a **merge commit** (not squash). If `develop` moves on while the PR is open, re-cut the branch from the new `develop` (`git push --force-with-lease origin origin/develop:release/vX.Y.Z`) so the `Version Bump` check stays green.
3. **Verify deployment:** after the merge, watch `Deploy Web (GitHub Pages)` (`gh run list --workflow deploy-web.yml --branch main --limit 1`, then `gh run watch <id>`) until the `Deploy Supabase backend (prod)` job, the web `build` / `deploy` jobs and the `Android` / `Publish stable APK` jobs are green; a failed `backend` job means nothing was released to Pages or GitHub Releases (inspect with `gh run view <id> --log-failed`, fix, and re-run). The Pages `deploy` step can take ~10 minutes. Then open `https://dmytrokutko.github.io/street_bridge/` (smoke case `SMK-22`; `version.json` shows the released version).
4. **Verify the tag and the APK:** `publish-apk` creates the tag `vX.Y.Z` on the merged commit together with the release; the owner's merge of the release PR is the permission, so do not tag by hand. Check the result, then run smoke case `SMK-37`:
   ```bash
   gh release view vX.Y.Z --json tagName,targetCommitish,isPrerelease,assets --jq '{tagName, targetCommitish, isPrerelease, assets: [.assets[].name]}'
   curl -sIL -o /dev/null -w '%{http_code} %{url_effective}\n' https://github.com/DmytroKutko/street_bridge/releases/latest/download/street-bridge.apk
   ```
   If only the APK jobs failed, fix the cause and re-run them (`gh run rerun <id> --failed`); a re-run on the same commit replaces the files. The job fails when `vX.Y.Z` already points at another commit. Any tag or release made outside CI still needs the owner's explicit permission.
5. **Next version:** the first PR into `develop` after the release raises `X.Y.Z` (§4); CI fails it otherwise.

Historical milestone tags (`v0.1-design`, `v0.2-architecture`, `v0.3-playable-mvp`) stay as they are; from `v1.0.1` on, tags follow `vX.Y.Z`.

## 6. Pre-Push Safety Check

Before committing or pushing, always verify `git status --short` to ensure no secrets (`.env*`, credentials, API keys) or unintended local files are staged.
