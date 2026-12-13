#!/usr/bin/env bash
# Verifies the `pubspec.yaml` version of a Pull Request against the release
# rules in `skills/personal/git-workflow.md` (§ Versioning). `develop` always
# carries the version of the NEXT release, so a release never adds commits that
# `develop` lacks and no `main → develop` back-merge is needed:
#
#   * PR into `develop` → build number N strictly greater than `develop`,
#                         X.Y.Z not lower than `develop` and strictly greater
#                         than `main` (the first PR after a release raises it).
#   * PR into `main`    → release candidate `release/vX.Y.Z` cut from `develop`
#                         without own commits: version equal to `develop`,
#                         X.Y.Z strictly greater than `main`, N not lower.
#
# Usage:
#   ./scripts/check-version-bump.sh <base-branch>
#       Compares the working tree `pubspec.yaml` with `origin/<base-branch>`
#       and the other long-lived branch (`origin/main` for a `develop` PR,
#       `origin/develop` for a `main` PR). Fetch both before running.
#   ./scripts/check-version-bump.sh <base-branch> <base-version> <head-version> <other-version>
#       Compares explicit `X.Y.Z+N` strings (used by self-tests); <other-version>
#       is `main`'s version for a `develop` PR and `develop`'s for a `main` PR.
set -euo pipefail

usage() {
  echo "Usage: $0 <develop|main> [<base-version> <head-version> <other-version>]" >&2
  exit 2
}

[[ $# -eq 1 || $# -eq 4 ]] || usage
base_branch="$1"

case "$base_branch" in
  develop) other_branch="main" ;;
  main) other_branch="develop" ;;
  *)
    echo "No version rule for base branch '${base_branch}'; skipping."
    exit 0
    ;;
esac

read_pubspec_version() {
  sed -n 's/^version:[[:space:]]*\([^[:space:]#]*\).*/\1/p' | head -n 1
}

if [[ $# -eq 4 ]]; then
  base_version="$2"
  head_version="$3"
  other_version="$4"
else
  base_version="$(git show "origin/${base_branch}:pubspec.yaml" | read_pubspec_version)"
  head_version="$(read_pubspec_version < pubspec.yaml)"
  other_version="$(git show "origin/${other_branch}:pubspec.yaml" | read_pubspec_version)"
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
parse "PR" "$head_version"
parse "Other (${other_branch})" "$other_version"

semver_of() { [[ "$1" =~ $version_regex ]] && echo "${BASH_REMATCH[1]} ${BASH_REMATCH[2]} ${BASH_REMATCH[3]}"; }
build_of() { [[ "$1" =~ $version_regex ]] && echo "${BASH_REMATCH[4]}"; }

# compare_semver <a> <b> → 1 when a > b, -1 when a < b, 0 when equal (X.Y.Z only).
compare_semver() {
  local -a a b
  read -r -a a <<< "$(semver_of "$1")"
  read -r -a b <<< "$(semver_of "$2")"
  local i
  for i in 0 1 2; do
    if ((10#${a[$i]} > 10#${b[$i]})); then
      echo 1
      return
    fi
    if ((10#${a[$i]} < 10#${b[$i]})); then
      echo -1
      return
    fi
  done
  echo 0
}

head_build="$(build_of "$head_version")"
base_build="$(build_of "$base_version")"

echo "Base ${base_branch}: ${base_version}"
echo "Other ${other_branch}: ${other_version}"
echo "PR head:      ${head_version}"

fail() {
  echo "::error::$1" >&2
  echo "Fix: set pubspec.yaml version as described in skills/personal/git-workflow.md (Versioning)." >&2
  exit 1
}

case "$base_branch" in
  develop)
    main_version="$other_version"
    (($(compare_semver "$head_version" "$base_version") >= 0)) ||
      fail "PR lowers X.Y.Z below develop (${base_version} → ${head_version})."
    ((10#$head_build > 10#$base_build)) ||
      fail "PR into develop must bump the build number: expected +$((10#$base_build + 1)), got +${head_build}."
    (($(compare_semver "$head_version" "$main_version") == 1)) ||
      fail "develop must carry the next release version: X.Y.Z must be greater than main (${main_version}); the first PR after a release raises it (e.g. patch +1)."
    ;;
  main)
    develop_version="$other_version"
    [[ "$head_version" == "$develop_version" ]] ||
      fail "Release PR into main must carry develop's version unchanged (${develop_version}), got ${head_version}: cut release/vX.Y.Z from the latest develop without own commits."
    (($(compare_semver "$head_version" "$base_version") == 1)) ||
      fail "Release PR into main must raise X.Y.Z above main (${base_version}), got ${head_version}."
    ((10#$head_build >= 10#$base_build)) ||
      fail "Release PR into main must not lower the build number: got +${head_build} vs +${base_build}."
    ;;
esac

echo "Version bump OK."
