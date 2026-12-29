#!/usr/bin/env bash
# Fails unless the APK is a non-debuggable release build signed with the expected certificate.
# Usage: bash tool/verify_apk.sh <apk> <file with expected certificate SHA-256>
set -euo pipefail
apk="$1"
expected="$(cat "$2")"
[ -s "$apk" ] || { echo "::error::APK not found: $apk"; exit 1; }

build_tools="$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"

# apksigner exits with an error if the signature is missing or invalid.
signing="$("$build_tools/apksigner" verify --verbose --print-certs "$apk")"
echo "$signing"
if ! grep -qiE "certificate SHA-256 digest: $expected" <<< "$signing"; then
  echo "::error::The APK is not signed with your release key"
  exit 1
fi

badging="$("$build_tools/aapt2" dump badging "$apk")"
grep -E '^(package|minSdkVersion|sdkVersion|targetSdkVersion)' <<< "$badging" || true
if grep -q '^application-debuggable' <<< "$badging"; then
  echo "::error::The APK is debuggable, so it is not a release build"
  exit 1
fi

bytes="$(stat -c %s "$apk")"
{
  echo "### Release APK verified"
  echo "- File: \`$(basename "$apk")\`"
  echo "- Size: $bytes bytes ($(awk "BEGIN{printf \"%.1f\", $bytes/1048576}") MiB)"
  echo "- Build: release (not debuggable)"
  echo "- Signature: valid, signed with your release key"
  echo "- Certificate SHA-256: \`$expected\`"
  echo "- APK SHA-256: \`$(sha256sum "$apk" | cut -d' ' -f1)\`"
} | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
