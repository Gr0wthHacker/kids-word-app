#!/usr/bin/env bash
# Signs an unsigned Letterlark app bundle with the upload key and makes a universal APK for testing.
# Usage: sign_release.sh UNSIGNED.aab KEY_DIR BUNDLETOOL.jar OUT_DIR
# KEY_DIR holds upload-keystore.jks and key.properties (never committed to git).
set -euo pipefail
AAB="$1"; KEYDIR="$2"; BT="$3"; OUT="$4"
PROPS="$KEYDIR/key.properties"
PW=$(grep '^storePassword=' "$PROPS" | cut -d= -f2-)
ALIAS=$(grep '^keyAlias=' "$PROPS" | cut -d= -f2-)
KS="$KEYDIR/upload-keystore.jks"
mkdir -p "$OUT"
cp "$AAB" "$OUT/letterlark-release.aab"
export SIGN_PW="$PW"
jarsigner -sigalg SHA256withRSA -digestalg SHA-256 -keystore "$KS" -storepass:env SIGN_PW "$OUT/letterlark-release.aab" "$ALIAS"
jarsigner -verify "$OUT/letterlark-release.aab" | tail -1
rm -f "$OUT/letterlark-universal.apks"
java -jar "$BT" build-apks --bundle="$OUT/letterlark-release.aab" --output="$OUT/letterlark-universal.apks" --mode=universal \
  --ks="$KS" --ks-key-alias="$ALIAS" --ks-pass="pass:$PW" --key-pass="pass:$PW"
(cd "$OUT" && rm -f universal.apk toc.pb && unzip -o -q letterlark-universal.apks universal.apk && mv universal.apk letterlark-universal.apk && rm -f letterlark-universal.apks)
sha256sum "$OUT"/letterlark-release.aab "$OUT"/letterlark-universal.apk
