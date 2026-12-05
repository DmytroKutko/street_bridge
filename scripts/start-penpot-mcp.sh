#!/usr/bin/env bash
set -euo pipefail

# Starts or checks the local Penpot MCP server (http://localhost:4401/mcp)
# and the Penpot plugin server (http://localhost:4400/manifest.json).
#
# Usage:
#   ./scripts/start-penpot-mcp.sh             # Start servers (auto-bootstraps if not built yet)
#   ./scripts/start-penpot-mcp.sh --bootstrap # Force reinstall, rebuild, and start
#   ./scripts/start-penpot-mcp.sh --check     # Check whether local servers are running
#   ./scripts/start-penpot-mcp.sh --help      # Show usage help
#
# Override installation path with:
#   PENPOT_MCP_DIR=/path/to/penpot-mcp ./scripts/start-penpot-mcp.sh

PENPOT_MCP_DIR="${PENPOT_MCP_DIR:-$HOME/tools/penpot-mcp}"
PLUGIN_PORT="${PENPOT_MCP_PLUGIN_PORT:-4400}"
MCP_PORT="${PENPOT_MCP_SERVER_PORT:-4401}"
MODE="start"

print_help() {
  cat <<EOF
Usage: $0 [OPTIONS]

Starts or inspects the local Penpot MCP server and Penpot Plugin server.

Options:
  --bootstrap   Reinstall dependencies, rebuild all packages, and start servers
  --check       Verify whether the plugin server ($PLUGIN_PORT) and MCP server ($MCP_PORT) are running
  -h, --help    Show this help message

Environment variables:
  PENPOT_MCP_DIR   Path to local penpot-mcp clone (default: \$HOME/tools/penpot-mcp)
EOF
}

is_port_open() {
  local port="$1"
  if command -v curl >/dev/null 2>&1; then
    curl -s --max-time 1 "http://localhost:${port}/" >/dev/null 2>&1
  else
    (echo >/dev/tcp/localhost/"$port") >/dev/null 2>&1 \
      || (echo >/dev/tcp/127.0.0.1/"$port") >/dev/null 2>&1
  fi
}

check_status() {
  local ok=0

  if is_port_open "$PLUGIN_PORT"; then
    echo "[OK] Penpot Plugin server is listening on http://localhost:${PLUGIN_PORT}/manifest.json"
  else
    echo "[DOWN] Penpot Plugin server is not listening on port ${PLUGIN_PORT}"
    ok=1
  fi

  if is_port_open "$MCP_PORT"; then
    echo "[OK] Penpot MCP server is listening on http://localhost:${MCP_PORT}/mcp"
  else
    echo "[DOWN] Penpot MCP server is not listening on port ${MCP_PORT}"
    ok=1
  fi

  return "$ok"
}

case "${1:-}" in
  "")
    MODE="start"
    ;;
  --bootstrap)
    MODE="bootstrap"
    ;;
  --check)
    MODE="check"
    ;;
  -h|--help)
    print_help
    exit 0
    ;;
  *)
    echo "Error: Unknown argument: $1" >&2
    print_help >&2
    exit 1
    ;;
esac

if [[ "$MODE" == "check" ]]; then
  check_status
  exit $?
fi

if [[ ! -d "$PENPOT_MCP_DIR" ]]; then
  echo "Error: Penpot MCP directory not found at: $PENPOT_MCP_DIR" >&2
  echo "Clone it first:" >&2
  echo "  git clone https://github.com/penpot/penpot-mcp.git \"$PENPOT_MCP_DIR\"" >&2
  exit 1
fi

if is_port_open "$PLUGIN_PORT" || is_port_open "$MCP_PORT"; then
  echo "Penpot MCP appears to be already running:"
  check_status || true
  echo ""
  echo "Stop the existing process first if you want to restart it."
  exit 0
fi

cd "$PENPOT_MCP_DIR"

echo "Starting Penpot MCP from: $PENPOT_MCP_DIR"
echo "  Plugin manifest: http://localhost:${PLUGIN_PORT}/manifest.json"
echo "  MCP endpoint:    http://localhost:${MCP_PORT}/mcp"
echo ""

if [[ "$MODE" == "bootstrap" ]] || [[ ! -d "node_modules" ]] || [[ ! -d "mcp-server/dist" ]]; then
  echo "Installing dependencies and building Penpot MCP components..."
  npm install
  exec npm run bootstrap
else
  exec npm run start:all
fi
