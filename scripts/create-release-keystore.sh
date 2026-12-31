#!/bin/sh
# Generate the release signing keystore once:
#   keystores/release.keystore       - the JKS keystore (gitignored)
#   keystores/release-password.txt   - its password (gitignored)
#
# One key per project: a dedicated key limits blast radius if it
# leaks. Back BOTH files up - losing either means existing installs
# can never be updated.
#
# Non-interactive: RELEASE_KEY_ALIAS / RELEASE_KEY_PASSWORD override
# the defaults.
set -eu
cd "$(dirname "$0")/.."

ALIAS="${RELEASE_KEY_ALIAS:-release}"
PASSWORD="${RELEASE_KEY_PASSWORD:-$(openssl rand -base64 24 | tr -d '=+/')}"

if [ -f keystores/release.keystore ]; then
	echo "keystores/release.keystore already exists - refusing to overwrite" >&2
	exit 1
fi

mkdir -p keystores
keytool -genkeypair -keystore keystores/release.keystore \
	-alias "$ALIAS" -keyalg RSA -keysize 2048 -validity 10950 \
	-storepass "$PASSWORD" -keypass "$PASSWORD" \
	-dname "CN=planet-learner"
printf '%s\n' "$PASSWORD" > keystores/release-password.txt
chmod 600 keystores/release.keystore keystores/release-password.txt
echo "wrote keystores/release.keystore (alias $ALIAS) + keystores/release-password.txt"
echo "Upload to repo secrets:"
echo "  gh secret set ANDROID_KEYSTORE_BASE64 --body \"\$(base64 -w0 keystores/release.keystore)\""
echo "  gh secret set ANDROID_KEY_ALIAS --body \"$ALIAS\""
echo "  gh secret set ANDROID_KEY_PASSWORD --body \"\$PASSWORD\""
