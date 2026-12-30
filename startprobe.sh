#!/bin/bash
# Prüft den echten Start mit Schlüsselbund. Nur für die Bau-Maschine.
A="$1/Contents/MacOS/Randnotiz"; D="$HOME/Library/Application Support/Randnotiz"
for i in 1 2; do "$A" > /tmp/start$i.txt 2>&1 & P=$!; sleep 5; kill -0 $P && echo "ok      Start $i läuft"; ls -l "$D"; shasum "$D/notizen.verschluesselt"; kill $P; sleep 1; cat /tmp/start$i.txt; done
security find-generic-password -s Randnotiz >/dev/null && echo "ok      Schlüssel liegt im Schlüsselbund"
