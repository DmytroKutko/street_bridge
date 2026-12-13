#!/usr/bin/env bash
# Verifies that a Pull Request bumps the `pubspec.yaml` version as required by
# the release rules in `skills/personal/git-workflow.md` (§ Versioning):
#
#   * PR into `develop` → build number N strictly greater, X.Y.Z not lower
#                         (feature/bug PRs); the `main → develop` back-merge
#                         passes with a greater X.Y.Z and the same N.
#   * PR into `main`    → X.Y.Z strictly greater (patch bump per release);
#                         build number N unchanged from `develop` (never lower).
#
# Usage:
#   ./scripts/check-version-bump.sh <base-branch>
#       Compares the working tree `pubspec.yaml` with `origin/<base-branch>`.
#   ./scripts/check-version-bump.sh <base-branch> <base-version> <head-version>
#       Compares two explicit `X.Y.Z+N` strings (used by self-tests).
set -euo pipefail

usage() {
  echo "Usage: $0 <develop|main> [<base-version> <head-version>]" >&2
  exit 2
}

[[ $# -eq 1 || $# -eq 3 ]] || usage
base_branch="$1"

read_pubspec_version() {
  sed -n 's/^version:[[:space:]]*\([^[:space:]#]*\).*/\1/p' | head -n 1
}

if [[ $# -eq 3 ]]; then
  base_version="$2"
  head_version="$3"
else
  base_version="$(git show "origin/${base_branch}:pubspec.yaml" | read_pubspec_version)"
  head_version="$(read_pubspec_version < pubspec.yaml)"
fi

version_regex='^([0-9]+)\.([0-9]+)\.([0-9]+)\+([0-9]+)$'

parse() {
  local label="$1" value="$2"
  if [[ ! "$value" =~ $version_regex ]]; then
    echo "::error::${label} version '${value}' is not in X.Y.Z+N format." >&2
    exit 1
  fi
}

parse "Base (${base_branch})" "$base_version"
[[ "$base_version" =~ $version_regex ]]
base_semver=("${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}")
base_build="${BASH_REMATCH[4]}"

parse "PR" "$head_version"
[[ "$head_version" =~ $version_regex ]]
head_semver=("${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}")
head_build="${BASH_REMATCH[4]}"

# Prints -1, 0 or 1 comparing head X.Y.Z with base X.Y.Z.
compare_semver() {
  local i
  for i in 0 1 2; do
    if ((10#${head_semver[$i]} > 10#${base_semver[$i]})); then
      echo 1
      return
    fi
    if ((10#${head_semver[$i]} < 10#${base_semver[$i]})); then
      echo -1
      return
    fi
  done
  echo 0
}

semver_cmp="$(compare_semver)"
build_bumped=$((10#$head_build > 10#$base_build))
build_lowered=$((10#$head_build < 10#$base_build))

echo "Base ${base_branch}: ${base_version}"
echo "PR head:      ${head_version}"

fail() {
  echo "::error::$1" >&2
  echo "Fix: rebase on origin/${base_branch} and set pubspec.yaml version as described in skills/personal/git-workflow.md (Versioning)." >&2
  exit 1
}

case "$base_branch" in
  develop)
    ((semver_cmp >= 0)) || fail "PR lowers X.Y.Z below develop (${base_version} → ${head_version})."
    ((build_lowered == 0)) || fail "PR lowers the build number below develop (+${head_build} < +${base_build})."
    # A release back-merge raises X.Y.Z and keeps N; every other PR bumps N.
    ((build_bumped == 1 || semver_cmp == 1)) || fail "PR into develop must bump the build number: expected +$((10#$base_build + 1)), got +${head_build}."
    ;;
  main)
    ((semver_cmp == 1)) || fail "Release PR into main must bump X.Y.Z (patch +1), got ${head_version} vs ${base_version}."
    ((build_lowered == 0)) || fail "Release PR into main must not lower the build number: got +${head_build} vs +${base_build}."
    ;;
  *)
    echo "No version rule for base branch '${base_branch}'; skipping."
    exit 0
    ;;
esac

echo "Version bump OK."
