#!/usr/bin/env bash
set -euo pipefail

# Starts or checks the official local Penpot MCP server (@penpot/mcp)
# and the companion Penpot Plugin server:
#   - Plugin manifest: http://localhost:4400/manifest.json
#   - MCP endpoint:    http://localhost:4401/mcp
#   - WebSocket bridge: ws://localhost:4402
#
# Usage:
#   ./scripts/start-penpot-mcp.sh             # Start via npx -y @penpot/mcp@next (2.20.0)
#   ./scripts/start-penpot-mcp.sh --bootstrap # Clear cached runtime and force fresh bootstrap
#   ./scripts/start-penpot-mcp.sh --check     # Check whether local servers are running
#   ./scripts/start-penpot-mcp.sh --help      # Show usage help
#
# Environment variables:
#   PENPOT_MCP_VERSION         npm dist-tag or version for @penpot/mcp (default: next)
#   PENPOT_MCP_SERVER_PORT     Port for the MCP server (default: 4401)
#   PENPOT_MCP_WEBSOCKET_PORT  Port for the WebSocket bridge (default: 4402)
#   PENPOT_MCP_PLUGIN_PORT     Port checked for the plugin server (default: 4400)

PENPOT_MCP_VERSION="${PENPOT_MCP_VERSION:-next}"
PLUGIN_PORT="${PENPOT_MCP_PLUGIN_PORT:-4400}"
MCP_PORT="${PENPOT_MCP_SERVER_PORT:-4401}"
WS_PORT="${PENPOT_MCP_WEBSOCKET_PORT:-4402}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/penpot-mcp"
MODE="start"

print_help() {
  cat <<EOF
Usage: $0 [OPTIONS]

Starts or inspects the official local Penpot MCP server (@penpot/mcp) and Plugin server.

Options:
  --bootstrap   Clear cached @penpot/mcp runtime ($CACHE_DIR), rebuild, and start servers
  --check       Verify whether the plugin server ($PLUGIN_PORT), MCP server ($MCP_PORT), and WebSocket bridge ($WS_PORT) are running
  -h, --help    Show this help message

Environment variables:
  PENPOT_MCP_VERSION         npm dist-tag or version (default: next; matches Penpot 2.20.x)
  PENPOT_MCP_SERVER_PORT     Port for the MCP server (default: 4401)
  PENPOT_MCP_WEBSOCKET_PORT  Port for the WebSocket bridge (default: 4402)
  PENPOT_MCP_PLUGIN_PORT     Port checked for the plugin server (default: 4400)
EOF
}

is_port_open() {
  local port="$1"
  if command -v curl >/dev/null 2>&1; then
    local code
    code="$(curl --noproxy '*' -s -o /dev/null -w '%{http_code}' --max-time 1 "http://localhost:${port}/" 2>/dev/null || true)"
    [[ -n "$code" && "$code" != "000" ]]
  else
    (echo >/dev/tcp/127.0.0.1/"$port") >/dev/null 2>&1 \
      || (echo >/dev/tcp/localhost/"$port") >/dev/null 2>&1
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

  if is_port_open "$WS_PORT"; then
    echo "[OK] Penpot WebSocket bridge is listening on ws://localhost:${WS_PORT}"
  else
    echo "[DOWN] Penpot WebSocket bridge is not listening on port ${WS_PORT}"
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

if ! command -v npx >/dev/null 2>&1; then
  echo "Error: npx is required (Node.js 20+)." >&2
  exit 1
fi

if is_port_open "$PLUGIN_PORT" || is_port_open "$MCP_PORT"; then
  echo "Penpot MCP appears to be already running:"
  check_status || true
  echo ""
  echo "Stop the existing process first if you want to restart it."
  exit 0
fi

if [[ "$MODE" == "bootstrap" ]] && [[ -d "$CACHE_DIR" ]]; then
  echo "Clearing cached @penpot/mcp runtime at: $CACHE_DIR"
  rm -rf "$CACHE_DIR"
fi

# Node.js 24+ no longer ships corepack by default, while @penpot/mcp@2.15.x
# launches `corepack pnpm run bootstrap` (authored for pnpm 10). Provide a
# lightweight fallback shim when corepack is missing.
if ! command -v corepack >/dev/null 2>&1; then
  SHIM_DIR="${CACHE_DIR}/bin"
  mkdir -p "$SHIM_DIR"
  cat > "${SHIM_DIR}/corepack" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == "pnpm" ]]; then
  shift
  exec npx -y pnpm@10 "$@"
fi
exec npx -y corepack "$@"
EOF
  chmod +x "${SHIM_DIR}/corepack"
  export PATH="${SHIM_DIR}:${PATH}"
fi

echo "Starting official @penpot/mcp@${PENPOT_MCP_VERSION}..."
echo "  Plugin manifest:  http://localhost:${PLUGIN_PORT}/manifest.json"
echo "  MCP endpoint:     http://localhost:${MCP_PORT}/mcp"
echo "  WebSocket bridge: ws://localhost:${WS_PORT}"
echo ""

export PENPOT_MCP_SERVER_PORT="$MCP_PORT"
export PENPOT_MCP_WEBSOCKET_PORT="$WS_PORT"
# Avoid interactive pnpm prompt when npx's node_modules is replaced on first run.
export pnpm_config_confirm_modules_purging=false

exec npx -y "@penpot/mcp@${PENPOT_MCP_VERSION}"
