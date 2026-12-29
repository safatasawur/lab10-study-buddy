#!/usr/bin/env bash
# Creates the Android release keystore OUTSIDE this repository.
# Needs only openssl (included in Git Bash on Windows, and in macOS and Linux).
# Usage: bash tool/make_keystore.sh
set -euo pipefail
umask 077

dir="$HOME/study-buddy-signing"
if [ -e "$dir" ]; then
  echo "$dir already exists. Not overwriting: losing this key means users cannot update the app." >&2
  exit 1
fi
mkdir -p "$dir"
cd "$dir"

openssl rand -hex 24 | tr -d '\r\n' > KEYSTORE_PASSWORD.txt

# MSYS_NO_PATHCONV stops Git Bash from rewriting "/CN=..." as a Windows path.
MSYS_NO_PATHCONV=1 openssl req -x509 -newkey rsa:2048 -sha256 -nodes -days 10000 \
  -subj "/CN=Study Buddy" -keyout key.pem -out cert.pem 2>/dev/null
openssl pkcs12 -export -name upload -inkey key.pem -in cert.pem \
  -out upload-keystore.p12 -passout file:KEYSTORE_PASSWORD.txt
rm -f key.pem cert.pem
openssl base64 -A -in upload-keystore.p12 -out KEYSTORE_BASE64.txt

echo "Done. Files are in: $dir"
echo "Back this folder up privately. Never commit it or send it to anyone."
