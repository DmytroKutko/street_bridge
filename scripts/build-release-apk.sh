#!/usr/bin/env bash
# Builds the universal prod APK (`lib/main_prod.dart`) signed with the permanent
# release key into `build/release-apk/street-bridge-vX.Y.Z.apk`. Used by
# `.github/workflows/build-android.yml` and for local release builds.
#
# Usage:
#   ./scripts/build-release-apk.sh
#       Fails unless the release key and every prod client value are present,
#       and fails if the finished APK is signed with the Android debug key.
#   ./scripts/build-release-apk.sh --allow-debug-signing
#       Compile check for Pull Requests: no key and no prod values needed.
#       Never publish this APK.
#
# Release key (first match wins):
#   ANDROID_KEYSTORE_BASE64 + ANDROID_KEYSTORE_PASSWORD   CI secrets
#   ANDROID_KEYSTORE_PATH [+ ANDROID_KEYSTORE_PASSWORD]   prompts for the password
#   android/key.properties                                see key.properties.example
# Prod client values come from the environment, then from `.env.prod`.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() {
  echo "::error::$1" >&2
  exit 1
}

allow_debug=false
case "${1:-}" in
  "") ;;
  --allow-debug-signing) allow_debug=true ;;
  *) fail "Unknown argument '$1'. Usage: $0 [--allow-debug-signing]" ;;
esac

if ! command -v flutter >/dev/null 2>&1; then
  export PATH="$HOME/.local/opt/flutter/bin:$PATH"
fi

temp_files=()
cleanup() { rm -f "${temp_files[@]}"; }
trap cleanup EXIT

# --- Prod client values -----------------------------------------------------

keys=(
  SUPABASE_URL SUPABASE_PUBLISHABLE_KEY
  FIREBASE_PROJECT_ID FIREBASE_MESSAGING_SENDER_ID
  FIREBASE_STORAGE_BUCKET FIREBASE_AUTH_DOMAIN
  FIREBASE_ANDROID_API_KEY FIREBASE_ANDROID_APP_ID
  GOOGLE_SERVER_CLIENT_ID
)
missing=()
for key in "${keys[@]}"; do
  if [[ -z "${!key:-}" && -f .env.prod ]]; then
    printf -v "$key" '%s' "$(sed -n "s/^${key}=//p" .env.prod | tail -n 1)"
  fi
  export "${key?}"
  [[ -n "${!key:-}" ]] || missing+=("$key")
done

flutter_args=()
if ((${#missing[@]} == 0)); then
  mkdir -p build
  defines=build/android-prod-defines.json
  temp_files+=("$defines")
  jq -n '$ENV | {
    SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY,
    FIREBASE_PROJECT_ID, FIREBASE_MESSAGING_SENDER_ID,
    FIREBASE_STORAGE_BUCKET, FIREBASE_AUTH_DOMAIN,
    FIREBASE_ANDROID_API_KEY, FIREBASE_ANDROID_APP_ID,
    GOOGLE_SERVER_CLIENT_ID
  }' >"$defines"
  flutter_args+=("--dart-define-from-file=$defines")

  # The Crashlytics SDK throws inside Firebase.initializeApp when its Gradle
  # plugin did not run, and that plugin needs google-services.json. Every value
  # in it is already a client value above, so it needs no secret of its own.
  google_services=android/app/google-services.json
  if [[ ! -f "$google_services" ]]; then
    temp_files+=("$google_services")
    jq -n '$ENV | {
      project_info: {
        project_number: .FIREBASE_MESSAGING_SENDER_ID,
        project_id: .FIREBASE_PROJECT_ID,
        storage_bucket: .FIREBASE_STORAGE_BUCKET
      },
      client: [{
        client_info: {
          mobilesdk_app_id: .FIREBASE_ANDROID_APP_ID,
          android_client_info: {package_name: "io.github.dkutko.streetbridge"}
        },
        oauth_client: [],
        api_key: [{current_key: .FIREBASE_ANDROID_API_KEY}],
        services: {appinvite_service: {other_platform_oauth_client: []}}
      }],
      configuration_version: "1"
    }' >"$google_services"
  fi
elif [[ "$allow_debug" == false ]]; then
  fail "Missing prod client values: ${missing[*]} (environment or .env.prod)."
fi

# --- Release key ------------------------------------------------------------

if [[ "$allow_debug" == false ]]; then
  if [[ -n "${ANDROID_KEYSTORE_BASE64:-}" ]]; then
    ANDROID_KEYSTORE_PATH="$(mktemp)"
    temp_files+=("$ANDROID_KEYSTORE_PATH")
    base64 --decode <<<"$ANDROID_KEYSTORE_BASE64" >"$ANDROID_KEYSTORE_PATH" ||
      fail "ANDROID_KEYSTORE_BASE64 is not valid base64."
  fi
  if [[ -n "${ANDROID_KEYSTORE_PATH:-}" ]]; then
    ANDROID_KEYSTORE_PATH="$(realpath "$ANDROID_KEYSTORE_PATH")"
    [[ -f "$ANDROID_KEYSTORE_PATH" ]] || fail "Keystore not found: $ANDROID_KEYSTORE_PATH"
    if [[ -z "${ANDROID_KEYSTORE_PASSWORD:-}" && -t 0 ]]; then
      read -rsp "Keystore password: " ANDROID_KEYSTORE_PASSWORD
      echo
    fi
    [[ -n "${ANDROID_KEYSTORE_PASSWORD:-}" ]] || fail "ANDROID_KEYSTORE_PASSWORD is not set."
    export ANDROID_KEYSTORE_PATH ANDROID_KEYSTORE_PASSWORD
  elif [[ ! -f android/key.properties ]]; then
    fail "No release key: set ANDROID_KEYSTORE_BASE64 or ANDROID_KEYSTORE_PATH, or create android/key.properties."
  fi
fi
# Gradle reads only the path and the password.
unset ANDROID_KEYSTORE_BASE64

# --- Build ------------------------------------------------------------------

version="$(sed -n 's/^version:[[:space:]]*\([^[:space:]+]*\).*/\1/p' pubspec.yaml | head -n 1)"
flutter build apk --release -t lib/main_prod.dart "${flutter_args[@]}"

# --- Verify the signature ---------------------------------------------------

sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
apksigner="$(find "$sdk/build-tools" -maxdepth 2 -name apksigner | sort -V | tail -n 1)"
[[ -n "$apksigner" ]] || fail "apksigner not found under $sdk/build-tools."

built=build/app/outputs/flutter-apk/app-release.apk
certs="$("$apksigner" verify --print-certs "$built")" || fail "APK signature verification failed."
if grep -q 'CN=Android Debug' <<<"$certs"; then
  [[ "$allow_debug" == true ]] || fail "The APK is signed with the debug key; refusing to release it."
  echo "Debug-signed APK (compile check only)."
fi

out_dir=build/release-apk
rm -rf "$out_dir"
mkdir -p "$out_dir"
apk="$out_dir/street-bridge-v${version}.apk"
cp "$built" "$apk"

fingerprint="$(sed -n 's/.*certificate SHA-256 digest: //p' <<<"$certs" | head -n 1)"
summary="$apk ($(($(stat -c %s "$apk") / 1000000)) MB), signer SHA-256: $fingerprint"
echo "$summary"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  echo "$summary" >>"$GITHUB_STEP_SUMMARY"
fi
