#!/usr/bin/env bash
set -euo pipefail

# Starts the local Penpot MCP server (http://localhost:4401/mcp)
# and the Penpot plugin server (http://localhost:4400/manifest.json).
#
# Usage:
#   ./scripts/start-penpot-mcp.sh             # Fast start (auto-bootstraps if not built yet)
#   ./scripts/start-penpot-mcp.sh --bootstrap # Force reinstall, rebuild, and start
#
# Override installation path with:
#   PENPOT_MCP_DIR=/path/to/penpot-mcp ./scripts/start-penpot-mcp.sh

PENPOT_MCP_DIR="${PENPOT_MCP_DIR:-$HOME/tools/penpot-mcp}"
FORCE_BOOTSTRAP=false

if [[ "${1:-}" == "--bootstrap" ]]; then
  FORCE_BOOTSTRAP=true
fi

if [[ ! -d "$PENPOT_MCP_DIR" ]]; then
  echo "Error: Penpot MCP directory not found at: $PENPOT_MCP_DIR" >&2
  echo "Clone it first:" >&2
  echo "  git clone https://github.com/penpot/penpot-mcp.git \"$PENPOT_MCP_DIR\"" >&2
  exit 1
fi

cd "$PENPOT_MCP_DIR"

echo "Starting Penpot MCP from: $PENPOT_MCP_DIR"
echo "  Plugin manifest: http://localhost:4400/manifest.json"
echo "  MCP endpoint:    http://localhost:4401/mcp"
echo ""

if [[ "$FORCE_BOOTSTRAP" == "true" ]] || [[ ! -d "node_modules" ]] || [[ ! -d "mcp-server/dist" ]]; then
  echo "Installing dependencies and building Penpot MCP components..."
  npm install
  exec npm run bootstrap
else
  exec npm run start:all
fi
