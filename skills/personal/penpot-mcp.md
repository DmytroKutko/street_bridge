# Skill: Penpot MCP (Base Setup & Connection)

> **Scope:** Operational workflow for connecting to and interacting with Penpot through the `penpot` MCP server. Visual design tokens, component guidelines, and screen specifications will be defined separately in `skills/project/design-system.md`.

## 1. Prerequisites & Health Check

Before calling any `penpot` MCP tool:

1. Verify local servers are running:
   ```bash
   ./scripts/start-penpot-mcp.sh --check
   ```
   * Plugin server: `http://localhost:4400/manifest.json`
   * Streamable HTTP MCP endpoint: `http://localhost:4401/mcp`
2. If the servers are not running, instruct the user to start them with:
   ```bash
   ./scripts/start-penpot-mcp.sh
   ```
3. Ensure the user has an open design file in Penpot with **Penpot MCP Plugin** open and showing **Connected to MCP server**.

> **Important:** The Penpot Plugin API operates inside an already open file. If `execute_code` returns `No Penpot plugin instances are currently connected`, ask the user to open **Penpot MCP Plugin** in their browser, click **Connect to MCP server**, and keep the plugin window open (closing it drops the WebSocket connection).

## 2. Available `penpot` MCP Tools

* `high_level_overview` — General Penpot Plugin API guide (read once per session if not already in context).
* `penpot_api_info` — Lookup specific Penpot API types and members (e.g., `Board`, `Text`, `FlexLayout`, `Library`).
* `execute_code` — Execute JavaScript directly inside the connected Penpot plugin context (`penpot`, `penpotUtils`, `storage`).
* `export_shape` — Export a shape or board as an image for visual verification.
* `import_image` — Import a local image file into the Penpot design.

## 3. Core Rules When Using `execute_code`

1. **Use `penpotUtils` helpers first:** Prefer `penpotUtils.getPages()`, `penpotUtils.shapeStructure()`, `penpotUtils.findShape()`, `penpotUtils.findShapes()`, and `penpotUtils.setParentXY()` instead of writing manual tree traversal.
2. **Respect container insertion rules:**
   * For standard (non-flex) boards/parents, use `parent.insertChild(parent.children.length, shape)` (do **not** use `parent.appendChild`).
   * For Flex Layout boards (`board.flex`), use `board.appendChild(shape)` in visual order.
3. **Use `resize(width, height)` for dimensions:** `width` and `height` are read-only; for `Text` elements, adjust `fontSize` rather than `resize()`.
4. **Avoid duplicate output:** Never `console.log()` data that you also `return` from `execute_code`.
5. **English-only design artifacts:** All page names, board names, layer names, and UI copy created in Penpot must be strictly in English.
