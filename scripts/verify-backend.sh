#!/usr/bin/env bash
set -euo pipefail

# Unified local & CI verification gate for Supabase TypeScript Edge Functions (Deno 2).
# Runs formatting check, linter, strict TypeScript type-checking, and Deno unit tests.

if ! command -v deno >/dev/null 2>&1; then
  if [ -x "$HOME/.deno/bin/deno" ]; then
    export PATH="$HOME/.deno/bin:$PATH"
  else
    echo "ERROR: deno binary not found in PATH or \$HOME/.deno/bin." >&2
    echo "Install Deno 2 (https://deno.com/) to run backend checks locally." >&2
    exit 1
  fi
fi

ROOT_CONFIG="supabase/functions/deno.json"

echo "==> 1/4 Checking TypeScript formatting (deno fmt)..."
deno fmt --check --config "$ROOT_CONFIG" supabase/functions

echo "==> 2/4 Running Deno linter (deno lint)..."
deno lint --config "$ROOT_CONFIG" supabase/functions

echo "==> 3/4 Running strict TypeScript type check (deno check)..."
while IFS= read -r -d '' shared_file; do
  deno check --config "$ROOT_CONFIG" "$shared_file"
done < <(find supabase/functions/_shared -type f -name '*.ts' -print0 2>/dev/null | sort -z)

while IFS= read -r -d '' fn_config; do
  fn_dir="$(dirname "$fn_config")"
  if [ -f "$fn_dir/index.ts" ]; then
    deno check --config "$fn_config" "$fn_dir/index.ts"
  fi
done < <(find supabase/functions -mindepth 2 -maxdepth 2 -name 'deno.json' -print0 2>/dev/null | sort -z)

echo "==> 4/4 Running Deno unit tests (deno test)..."
deno test --config "$ROOT_CONFIG" --permit-no-files supabase/functions

echo "ALL BACKEND CHECKS PASSED."
