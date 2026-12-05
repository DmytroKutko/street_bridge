#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if ! command -v docker >/dev/null 2>&1; then
  echo "Error: Docker is required to run local Supabase (dev flavor)." >&2
  exit 1
fi

if ! command -v npx >/dev/null 2>&1; then
  echo "Error: Node.js / npx is required to run Supabase CLI." >&2
  exit 1
fi

echo "Starting local Supabase stack (dev flavor)..."
npx --yes supabase start
echo ""
echo "Local Supabase status & client credentials:"
npx --yes supabase status
