# Street Bridge

**Street Bridge** is a mobile card game built with **Flutter** and **Flame** for Android and iOS.

> This repository is in early active development. Documentation, UI design, and gameplay features are being added iteratively.

## Design

UI layouts and visual specifications are maintained in **Penpot** (public read-only access):

* **Live design (view-only):** [Street Bridge - Main Design](https://design.penpot.app/?screen=viewer&file-id=eefcddd4-c46e-813b-8009-0c8d046717db&page-id=eefcddd4-c46e-813b-8009-0c8d046717dc&section=interactions&index=0&share-id=cf2f0c14-6a86-4a2c-9d65-0d5eab6f121a)
* **Penpot & local MCP setup guide:** [`docs/penpot-setup.md`](docs/penpot-setup.md)

## AI Agent Instructions & `skills/`

All AI agent rules and workflows are routed from [`AGENTS.md`](AGENTS.md) (with [`CLAUDE.md`](CLAUDE.md) referencing `@AGENTS.md` for Claude Code compatibility) and organized inside the open `skills/` directory:

```text
skills/
├── project/    # Shared project-wide guidelines (design system, architecture, Flame, QA)
└── personal/   # Individual developer workflow habits (Git workflow, code review, local tooling)
```

> **Why is `skills/` open and tracked in Git?**
> In commercial teams, AI instructions are often placed inside harness-specific hidden directories (`.claude/`, `.gemini/`, `.codex/`, etc.), and personal workflow skills (`skills/personal/`) are usually kept local in `.gitignore`. In this repository, everything is intentionally stored in a single open `skills/` folder for transparency, cross-model portability, and educational purposes.

## QA & Testing Documentation (`docs/qa/`)

Step-by-step smoke tests and QA verification procedures will live in `docs/qa/` following a **Docs-as-Code** approach.

> In larger product teams, test cases and QA plans may alternatively live in external tools such as Notion, Google Docs, or Jira and be accessed by agents via MCP.
