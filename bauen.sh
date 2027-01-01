#!/bin/bash
# Baut eine App. Nur auf einem Mac. Aufruf: ./bauen.sh Dockinseln|Kachelfeld [Zielordner]
set -euo pipefail
cd "$(dirname "$0")"; N="$1"; O="$(echo "$N" | tr A-Z a-z)"; ZIEL="${2:-$PWD/fertig}"; APP="$ZIEL/$N.app"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"; TMP="$(mktemp -d)"; P=()
for a in arm64 x86_64; do swiftc -O -swift-version 5 -suppress-warnings -target "$a-apple-macos14.0" gemeinsam/*.swift "$O"/*.swift -o "$TMP/$a" & P+=($!); done
for j in "${P[@]}"; do wait "$j"; done
lipo -create "$TMP/arm64" "$TMP/x86_64" -output "$APP/Contents/MacOS/$N"; cp "$O/Info.plist" "$APP/Contents/"; mkdir "$TMP/R.iconset"
for s in 16 32 128 256 512; do sips -z $s $s "$O/symbol.png" --out "$TMP/R.iconset/icon_${s}x${s}.png" >/dev/null; sips -z $((s*2)) $((s*2)) "$O/symbol.png" --out "$TMP/R.iconset/icon_${s}x${s}@2x.png" >/dev/null; done
iconutil -c icns "$TMP/R.iconset" -o "$APP/Contents/Resources/$N.icns"; codesign --force --sign - "$APP"; codesign --verify --strict "$APP"; echo "Fertig: $APP"
