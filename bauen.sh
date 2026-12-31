#!/bin/bash
# Baut Lichtsprung.app. Nur auf einem Mac. Aufruf: ./bauen.sh [Zielordner]
set -euo pipefail
cd "$(dirname "$0")"
ZIEL="${1:-$PWD/fertig}"; APP="$ZIEL/Lichtsprung.app"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
TMP="$(mktemp -d)"
for a in arm64 x86_64; do swiftc -O -swift-version 5 -target "$a-apple-macos14.0" quelle/*.swift -o "$TMP/$a" & done
for j in $(jobs -p); do wait "$j"; done
lipo -create "$TMP/arm64" "$TMP/x86_64" -output "$APP/Contents/MacOS/Lichtsprung"
cp quelle/Info.plist "$APP/Contents/"; cp -R web "$APP/Contents/Resources/web"
mkdir "$TMP/L.iconset"
for s in 16 32 128 256 512; do
  sips -z $s $s symbol.png --out "$TMP/L.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) symbol.png --out "$TMP/L.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$TMP/L.iconset" -o "$APP/Contents/Resources/Lichtsprung.icns"
codesign --force --sign - "$APP"; codesign --verify --strict "$APP"
echo "Fertig: $APP"
