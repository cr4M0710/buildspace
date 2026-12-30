#!/bin/bash
# Prüft das Skript für Apple Notizen und den echten Start mit Schlüsselbund. Nur für die Bau-Maschine.
A="$1/Contents/MacOS/Randnotiz"; D="$HOME/Library/Application Support/Randnotiz"
for i in 1 2; do "$A" > /tmp/start$i.txt 2>&1 & P=$!; sleep 5; kill -0 $P && echo "ok      Start $i läuft"; ls -l "$D"; shasum "$D/notizen.verschluesselt"; kill $P; sleep 1; cat /tmp/start$i.txt; done
security find-generic-password -s Randnotiz >/dev/null && echo "ok      Schlüssel liegt im Schlüsselbund"
python3 - <<'P' > /tmp/s.js
s=open('quelle/Abgleich.swift').read(); print(s.split('skript = #"""')[1].split('"""#')[0])
P
for db in "$HOME/Library/Application Support/com.apple.TCC/TCC.db" "/Library/Application Support/com.apple.TCC/TCC.db"; do sudo sqlite3 "$db" "select service,client,auth_value,indirect_object_identifier from access where service like '%AppleEvents%' limit 12" 2>&1 | sed 's/^/TCC /'; done
open -a Notes; sleep 12; screencapture -x fotos/40-notes.png
r() { perl -e 'alarm 60; exec @ARGV' osascript -l JavaScript -e "$(cat /tmp/s.js)" "$1" 2>&1; }
(sleep 25; screencapture -x fotos/41-notes.png) &
echo "ok  JXA liste: $(r '{"tu":"liste","ordner":"Randnotiz"}')"
N=$(r '{"tu":"neu","ordner":"Randnotiz","html":"<div><h1>Titel</h1></div><div>Hallo <b>Welt</b></div><div><br></div><ul><li>eins</li><li>zwei</li></ul><div>Ende</div>"}'); echo "ok  JXA neu: $N"
I=$(echo "$N" | python3 -c 'import json,sys;print(json.load(sys.stdin)["id"])')
echo "ok  JXA lies: $(r "{\"tu\":\"lies\",\"ordner\":\"Randnotiz\",\"id\":\"$I\"}")"
echo "ok  JXA schreib: $(r "{\"tu\":\"schreib\",\"ordner\":\"Randnotiz\",\"id\":\"$I\",\"html\":\"<div><h1>Neu</h1></div><div>x</div>\"}")"
echo "ok  JXA lies2: $(r "{\"tu\":\"lies\",\"ordner\":\"Randnotiz\",\"id\":\"$I\"}")"
echo "ok  JXA liste2: $(r '{"tu":"liste","ordner":"Randnotiz"}')"
true
