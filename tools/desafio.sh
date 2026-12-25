#!/bin/bash
# Junta levels/antigas/json/81.json a 130.json em levels/desafio.json: o modo Desafio, fases 1001 a 1050 no código (scripts/main.gd HARD)
# Depois: tools/assets.sh --sem-icones --novos
cd "$(dirname "$0")/.."; { echo '['; for ((i=81; i<=130; i++)); do jq -c '.hard=2' levels/antigas/json/$i.json; done | sed '$!s/$/,/'; echo ']'; } > levels/desafio.json; jq length levels/desafio.json
