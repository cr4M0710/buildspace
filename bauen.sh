#!/bin/bash
# Baut Klassentresor.app (Apple Silicon). Nur auf einem Mac. Aufruf: ./bauen.sh [Zielordner]
set -euo pipefail
cd "$(dirname "$0")"; ZIEL="${1:-$PWD/fertig}"; APP="$ZIEL/Klassentresor.app"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"; TMP="$(mktemp -d)"
swiftc -O -swift-version 5 -target arm64-apple-macos14.0 quelle/*.swift -o "$APP/Contents/MacOS/Klassentresor"
cp quelle/Info.plist "$APP/Contents/"; cp schrift/*.ttf "$APP/Contents/Resources/"; mkdir "$TMP/K.iconset"
for s in 16 32 128 256 512; do sips -z $s $s symbol.png --out "$TMP/K.iconset/icon_${s}x${s}.png" >/dev/null; sips -z $((s*2)) $((s*2)) symbol.png --out "$TMP/K.iconset/icon_${s}x${s}@2x.png" >/dev/null; done
iconutil -c icns "$TMP/K.iconset" -o "$APP/Contents/Resources/Klassentresor.icns"
codesign --force --options runtime --sign - "$APP"; codesign --verify --strict "$APP"; echo "Fertig: $APP"
