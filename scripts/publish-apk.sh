#!/usr/bin/env bash
# Publishes the APK built by `scripts/build-release-apk.sh` as a GitHub Release
# asset. Run by CI (needs GH_TOKEN with `contents: write`); a manual run needs
# the owner's explicit permission.
#
# Usage:
#   ./scripts/publish-apk.sh stable   # `main`: release vX.Y.Z, marked as latest
#   ./scripts/publish-apk.sh test     # `develop`: the single rolling pre-release
#
# The README links to fixed asset names (`street-bridge.apk` of the latest
# release, `street-bridge-test.apk` of `test-build`), so it never changes.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() {
  echo "::error::$1" >&2
  exit 1
}

pubspec_version="$(sed -n 's/^version:[[:space:]]*\([^[:space:]#]*\).*/\1/p' pubspec.yaml | head -n 1)"
version="${pubspec_version%%+*}"
build_number="${pubspec_version##*+}"
commit="${GITHUB_SHA:-$(git rev-parse HEAD)}"
apk="build/release-apk/street-bridge-v${version}.apk"
[[ -f "$apk" ]] || fail "APK not found: $apk (run scripts/build-release-apk.sh first)."

# Prints the commit a remote tag points at (peeled when annotated), or nothing.
remote_tag_commit() {
  git ls-remote origin "refs/tags/$1" "refs/tags/$1^{}" | tail -n 1 | cut -f 1
}

publish_stable() {
  local tag="v$version" tag_commit previous_tag
  local stable_apk=build/release-apk/street-bridge.apk
  cp "$apk" "$stable_apk"

  tag_commit="$(remote_tag_commit "$tag")"
  if [[ -n "$tag_commit" && "$tag_commit" != "$commit" ]]; then
    fail "Tag $tag already points at $tag_commit, not at $commit: raise X.Y.Z in pubspec.yaml."
  fi

  # A re-run for the same commit only replaces the files.
  if gh release view "$tag" >/dev/null 2>&1; then
    gh release upload "$tag" "$apk" "$stable_apk" --clobber
    return
  fi

  previous_tag="$(
    { git ls-remote --tags --refs origin 'v*' | sed 's|.*refs/tags/||' && echo "$tag"; } |
      grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -uV | grep -Fx -B 1 "$tag" | head -n 1
  )"
  local notes_args=(--generate-notes)
  [[ "$previous_tag" == "$tag" ]] || notes_args+=(--notes-start-tag "$previous_tag")

  # Creates the tag on $commit as well.
  gh release create "$tag" "$apk" "$stable_apk" \
    --target "$commit" \
    --title "Street Bridge $tag" \
    --latest \
    "${notes_args[@]}"
}

publish_test() {
  local tag=test-build
  local test_apk=build/release-apk/street-bridge-test.apk
  local repository="${GITHUB_REPOSITORY:-DmytroKutko/street_bridge}"

  # Re-running an old workflow must not replace a newer test build.
  local develop_commit
  develop_commit="$(git ls-remote origin refs/heads/develop | cut -f 1)"
  if [[ "$develop_commit" != "$commit" ]]; then
    echo "::notice::develop has moved past $commit; leaving the test build to the newer run."
    return
  fi
  cp "$apk" "$test_apk"

  if gh release view "$tag" >/dev/null 2>&1; then
    gh release delete "$tag" --cleanup-tag --yes
  fi

  # No --target: the tag lands on the default branch. GITHUB_TOKEN may not
  # create a release on a commit whose workflow files differ from `main`, which
  # is normal for `develop`; the real commit is named in the notes instead.
  gh release create "$tag" "$test_apk" \
    --prerelease \
    --latest=false \
    --title "Test build v$version ($build_number)" \
    --notes "Automatic build of \`develop\` at [\`${commit:0:7}\`](https://github.com/$repository/commit/$commit), replaced on every merge. The tag and the source archives below belong to \`main\`, not to this build.

It uses the production server, so unreleased features may not work until the next release. To go back to an older stable version, uninstall this build first."
}

case "${1:-}" in
  stable) publish_stable ;;
  test) publish_test ;;
  *) fail "Usage: $0 <stable|test>" ;;
esac
