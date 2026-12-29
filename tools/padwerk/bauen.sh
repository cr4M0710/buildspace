#!/bin/bash
# Baut Padwerk.app (Apple Silicon und Intel). Nur auf einem Mac. Aufruf: tools/padwerk/bauen.sh [Zielordner]
set -euo pipefail
cd "$(dirname "$0")"
ZIEL="${1:-$PWD/fertig}"; APP="$ZIEL/Padwerk.app"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
TMP="$(mktemp -d)"
for a in arm64 x86_64; do
  swiftc -O -swift-version 5 -target "$a-apple-macos14.0" quelle/*.swift -o "$TMP/$a" \
    -framework AppKit -framework WebKit -framework Carbon -framework CoreAudio -framework AudioToolbox -framework ServiceManagement
done
lipo -create "$TMP/arm64" "$TMP/x86_64" -output "$APP/Contents/MacOS/Padwerk"
cp quelle/Info.plist "$APP/Contents/"
cp -R ui "$APP/Contents/Resources/ui"
mkdir "$TMP/P.iconset"
for s in 16 32 128 256 512; do
  sips -z $s $s symbol.png --out "$TMP/P.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) symbol.png --out "$TMP/P.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$TMP/P.iconset" -o "$APP/Contents/Resources/Padwerk.icns"
codesign --force --options runtime --sign - "$APP"
codesign --verify --strict "$APP"
echo "Fertig: $APP"
