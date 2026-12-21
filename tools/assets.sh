#!/bin/bash
# Regera modelos e ícones a partir de levels/levels.json
cd "$(dirname "$0")/.."; mkdir -p build
B="blender -b --factory-startup --python-exit-code 1 -P"
($B tools/blender/blocks.py > build/b.log 2>&1; echo "peças $?") &
for i in 0 1 2 3; do ($B tools/blender/trays.py -- $i 4 > build/t$i.log 2>&1; echo "bandejas $i: $?") & done
[ "$1" = "--sem-icones" ] || ($B tools/blender/icons.py -- coin hammer magnet freeze star logo app app_fg app_bg > build/i.log 2>&1; echo "ícones $?") &
wait
