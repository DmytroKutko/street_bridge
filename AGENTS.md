# Street Bridge — Agent Instructions

This file is the single source of truth for all AI coding agents working on the **Street Bridge** repository.

## 1. Project Overview

* **Name:** Street Bridge
* **Type:** Mobile card game built with **Flutter** and **Flame** (Android & iOS)
* **Application / Bundle ID:** `io.github.dkutko.streetbridge`
* **Architecture:** Clean Architecture (`presentation` → `domain` → `data`) with BLoC, UseCases, Repositories, and Local/Remote Data Sources

## 2. Core Rules

1. **Strict English-Only Repository:**
   * All files tracked in this repository — code, comments, commit messages, PR titles, documentation, skills, design labels, and UI strings — **must be written strictly in English**.
   * Conversations with the user may happen in another language, but repository artifacts must remain English-only until multi-language localization is explicitly requested.
2. **Git Workflow (`main` + `develop` + `feature/*` / `bug/*`):**
   * Never commit directly to `main` or `develop`.
   * Create working branches from `develop` using `feature/*` or `bug/*` prefixes and merge via GitHub Pull Request into `develop`.
   * Read `skills/personal/git-workflow.md` before performing Git operations.
3. **Stay Strictly in Scope:**
   * Implement only the requested stage or task. Do not jump ahead into unrequested features, architecture layers, or UI code.
4. **Zero Harness Zoo:**
   * Do not commit tool-specific hidden directories (`.claude/`, `.gemini/`, `.codex/`, `.qwen/`, `.cursor/`, `.windsurf/`) into the repository. Keep shared instructions in `AGENTS.md` and `skills/`.
5. **Clean Architecture Boundaries:**
   * Keep business logic out of UI widgets and keep data sources (Drift, Supabase, Secure Storage, Sockets) behind Repositories and UseCases.
6. **Protect Secrets & Private Files:**
   * Never commit `.env*`, Firebase config keys, tokens, or local private notes listed in `.gitignore`.

## 3. Skill Routing Table

Read the relevant skill file **before** starting work in that area:

| Task / Area | Skill File |
| --- | --- |
| Git branching, Conventional Commits, PRs, tags | [`skills/personal/git-workflow.md`](skills/personal/git-workflow.md) |
| Pre-commit and Pull Request self-review | [`skills/personal/code-review.md`](skills/personal/code-review.md) |
| Penpot MCP server connection & canvas automation | [`skills/personal/penpot-mcp.md`](skills/personal/penpot-mcp.md) |

*(Project-wide skills under `skills/project/` — design system, architecture, Flame engine, dependency maintenance, and QA smoke runner — will be registered here as their stages are implemented.)*
