# Skill: Git Workflow

This skill defines the branching model, commit conventions, Pull Request flow, and tagging rules for **Street Bridge**.

## 1. Branch Structure

| Branch / Prefix | Purpose |
| --- | --- |
| `main` | Stable milestone releases only. Never commit directly to `main`. |
| `develop` | Primary integration branch. All working branches start from and merge into `develop`. Never commit directly to `develop`. |
| `feature/<name>` | All stages, features, infrastructure, documentation, design, and test work (e.g., `feature/02-ai-skills-and-docs`). |
| `bug/<name>` | Bug fixes (e.g., `bug/fix-lobby-reconnect`). |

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
5. **Milestone releases to `main`:** Merge `develop` → `main` via Pull Request only when reaching a verified milestone release (e.g., `v0.1-design`, `v0.2-architecture`, `v0.3-playable-mvp`, `v1.0.0`).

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

## 4. Release Tags

Use annotated tags on `main` for milestone checkpoints:

```bash
git tag -a v0.1-design -m "v0.1-design: Penpot design system and MVP screens"
git push origin v0.1-design
```

## 5. Pre-Push Safety Check

Before committing or pushing, always verify `git status --short` to ensure no secrets (`.env*`, credentials, API keys) or unintended local files are staged.
