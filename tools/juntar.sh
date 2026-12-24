#!/bin/bash
# Junta levels/novas/N.json (81, 82, ... sem buraco) no fim de levels/levels.json
cd "$(dirname "$0")/.."; n=81; while [ -f levels/novas/$n.json ]; do n=$((n+1)); done
{ echo '['; jq -c '.[:80][]' levels/levels.json; for ((i=81; i<n; i++)); do jq -c . levels/novas/$i.json; done; } | sed '2,$ s/$/,/; $ s/,$//' > build/juntas.json; echo ']' >> build/juntas.json
jq -e length build/juntas.json && cp build/juntas.json levels/levels.json
