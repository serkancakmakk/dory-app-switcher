#!/bin/bash
#
# One-time setup: creates a stable self-signed code-signing identity named
# "SwapApp Dev" in your LOGIN keychain and trusts it for code signing only.
#
# Why: ad-hoc signatures change every build and silently invalidate the
# Accessibility permission. A stable identity keeps that permission across
# rebuilds, so you only grant it once.
#
# You will be asked for your login password ONCE (to trust the certificate).
#
set -euo pipefail

NAME="SwapApp Dev"
LOGIN_KC="$HOME/Library/Keychains/login.keychain-db"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if security find-identity -v -p codesigning 2>/dev/null | grep -q "$NAME"; then
    echo "✓ Identity \"$NAME\" already set up. Nothing to do."
    exit 0
fi

echo "▶ Generating self-signed code-signing certificate…"
openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
    -keyout "$TMP/key.pem" -out "$TMP/cert.pem" \
    -subj "/CN=$NAME" \
    -addext "extendedKeyUsage=codeSigning" \
    -addext "basicConstraints=critical,CA:false" >/dev/null 2>&1

# Legacy-encrypted PKCS#12 so Apple's `security` can import it.
openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
    -out "$TMP/id.p12" -passout pass:swapapp \
    -legacy -certpbe PBE-SHA1-3DES -keypbe PBE-SHA1-3DES -macalg sha1 >/dev/null 2>&1

echo "▶ Importing into login keychain…"
security import "$TMP/id.p12" -k "$LOGIN_KC" -P swapapp -A -T /usr/bin/codesign >/dev/null

echo "▶ Trusting the certificate for code signing (enter your password if asked)…"
security add-trusted-cert -r trustRoot -p codeSign -k "$LOGIN_KC" "$TMP/cert.pem"

echo "✓ Done. Now run:  ./build-app.sh release"
echo "  On the first build, click \"Always Allow\" if codesign asks for key access."
echo "  Then grant Accessibility once — it will persist across rebuilds."
