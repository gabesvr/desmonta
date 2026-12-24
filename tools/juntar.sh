#!/bin/bash
# Põe build/fases/N.json (de tools/fases.sh) no lugar das fases N de levels/levels.json
cd "$(dirname "$0")/.."; n=$(jq length levels/levels.json)
{ echo '['; for ((i=1; i<=n; i++)); do if [ -s build/fases/$i.json ]; then jq -c . build/fases/$i.json; else jq -c ".[$i-1]" levels/levels.json; fi; done | sed '$!s/$/,/'; echo ']'; } > build/juntas.json
jq -e length build/juntas.json && cp build/juntas.json levels/levels.json
