#!/usr/bin/env bash
set -euo pipefail

# Unified local & CI verification gate for Street Bridge.
# Runs formatting check, static analysis, file-size guard, and Flutter tests.

if ! command -v flutter >/dev/null 2>&1; then
  if [ -x "$HOME/.local/opt/flutter/bin/flutter" ]; then
    export PATH="$HOME/.local/opt/flutter/bin:$PATH"
  else
    echo "ERROR: flutter binary not found in PATH or \$HOME/.local/opt/flutter/bin" >&2
    exit 1
  fi
fi

echo "==> 1/4 Checking Dart formatting..."
dart format --output=none --set-exit-if-changed lib test

echo "==> 2/4 Running flutter analyze..."
flutter analyze

echo "==> 3/4 Checking source file sizes..."
./scripts/check-file-sizes.sh

echo "==> 4/4 Running flutter test..."
flutter test

echo "ALL CHECKS PASSED."
