# Penpot Design Workspace & Local MCP Setup

This document explains why **Penpot** is connected to the Street Bridge repository, how contributors can work on designs manually without AI, and how to run the local Penpot MCP server using the repository helper script.

---

## 1. What We Connected and Why

* **[Penpot](https://design.penpot.app/)** is an open-source, browser-based design and prototyping platform used as the single source of truth for Street Bridge UI layouts, design tokens, and visual specs.
* **[Penpot MCP](https://github.com/penpot/penpot-mcp)** is an optional local bridge that lets AI agents inspect and edit Penpot files through the Penpot Plugin API over the Model Context Protocol (MCP).
* **[`scripts/start-penpot-mcp.sh`](../scripts/start-penpot-mcp.sh)** is a convenience script in this repository for starting, bootstrapping, and health-checking the local Penpot MCP server and its companion plugin server.

---

## 2. Working in Penpot Without AI (Manual Contributors)

You do **not** need Node.js, the MCP server, or any local scripts to view or work with the design:

* **Public read-only design link:** [Street Bridge - Main Design](https://design.penpot.app/?screen=viewer&file-id=eefcddd4-c46e-813b-8009-0c8d046717db&page-id=eefcddd4-c46e-813b-8009-0c8d046717dc&section=interactions&index=0&share-id=cf2f0c14-6a86-4a2c-9d65-0d5eab6f121a)

For project editors contributing directly in Penpot:

1. Sign in to [https://design.penpot.app](https://design.penpot.app).
2. Open the **Street Bridge** project and the **Street Bridge - Main Design** file.
3. Add or update pages, boards, components, and typography directly in the Penpot web editor.
4. Keep all UI labels, component names, and annotations in **English** (matching the repository language rule).
5. Export updated reference screens when ready to sync with the repository (`design/screens/` will be added during the UI design milestone).

---

## 3. Running the Local Penpot MCP Server (Scripted Workflow)

Use this workflow if you want to run the local Penpot plugin server and MCP bridge (for AI-assisted design or automated design inspection).

### Prerequisites

* **Node.js** v22+ and **npm**
* **Git**
* A modern browser (Firefox works out of the box; Chromium-based browsers require allowing local network access to `localhost`)

### Step 1: One-Time Installation

Clone the official `penpot-mcp` repository **outside** the `street_bridge` repository (default location expected by the script is `~/tools/penpot-mcp`):

```bash
mkdir -p ~/tools
git clone https://github.com/penpot/penpot-mcp.git ~/tools/penpot-mcp
```

*(If you clone it somewhere else, set `PENPOT_MCP_DIR=/your/custom/path` when running the script.)*

### Step 2: Start the Servers via Script

From the root of the `street_bridge` repository:

```bash
./scripts/start-penpot-mcp.sh
```

What the script does:

* On the **first run** (when `node_modules` or `mcp-server/dist` is missing), it automatically installs dependencies, builds all packages, and starts both servers (`npm install && npm run bootstrap`).
* On **subsequent runs**, it skips rebuilding and starts both servers directly (`npm run start:all`).
* If servers are **already running**, it reports their status and exits cleanly instead of failing with a port conflict.

Useful flags:

```bash
./scripts/start-penpot-mcp.sh --check      # Check whether ports 4400 and 4401 are listening
./scripts/start-penpot-mcp.sh --bootstrap  # Force reinstall and rebuild all packages
./scripts/start-penpot-mcp.sh --help       # Print script options
```

### Default Local Ports

| Port | Service | Purpose |
| --- | --- | --- |
| `4400` | Penpot Plugin Server | Serves `http://localhost:4400/manifest.json` for Penpot browser plugin |
| `4401` | Penpot MCP Server | Streamable HTTP MCP endpoint at `http://localhost:4401/mcp` |
| `4402` | WebSocket Bridge | Live communication channel between the browser plugin and MCP server |
| `4403` | REPL Server | Optional local debugging REPL |

> **Note on local backend ports:** Local Supabase CLI uses ports `54321–54324`, so Penpot MCP ports `4400–4403` do not conflict with local Supabase development.

### Step 3: Load & Connect the Plugin in Penpot

1. Open your design file in [https://design.penpot.app](https://design.penpot.app).
2. Open the **Plugins** menu (`Ctrl+Alt+P` or the Plugins icon in the toolbar).
3. Install/load a plugin by URL:
   ```text
   http://localhost:4400/manifest.json
   ```
4. Approve the plugin permission prompt (**Allow**).
5. Launch **Penpot MCP Plugin** and click **"Connect to MCP server"**.
6. Wait until the status changes to **Connected to MCP server**.

> **Important:** Keep the **Penpot MCP Plugin** popup window open while using MCP. Closing the plugin window immediately closes the WebSocket connection.

### Step 4: Connect an MCP Client (Optional, for AI Tools)

Configure your MCP-compatible client (such as Antigravity) to point to the Streamable HTTP endpoint:

```json
{
  "mcpServers": {
    "penpot": {
      "serverUrl": "http://localhost:4401/mcp"
    }
  }
}
```

Reload/refresh MCP servers in your client so the `penpot` tools (`execute_code`, `penpot_api_info`, `export_shape`, `import_image`, `high_level_overview`) become available.

---

## 4. Troubleshooting

* **`No Penpot plugin instances are currently connected`:**
  The MCP server is running, but the browser plugin is not connected. Re-open **Penpot MCP Plugin** inside your Penpot file, click **Connect to MCP server**, and keep the plugin window open.
* **Blank plugin panel or blocked `localhost` request in Chrome/Brave:**
  Chromium browsers enforce Private Network Access (PNA) when `https://design.penpot.app` connects to `http://localhost:4400`. Approve the browser's "Allow local network access" prompt, disable Brave Shields for `design.penpot.app`, or use Firefox.
* **Directory not found when running the script:**
  Clone `penpot/penpot-mcp` into `~/tools/penpot-mcp` or pass `PENPOT_MCP_DIR=/path/to/penpot-mcp ./scripts/start-penpot-mcp.sh`.
