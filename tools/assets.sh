#!/bin/bash
# Regera modelos e ícones a partir de levels/levels.json
#   --sem-icones  só peças e bandejas      --novos  só as peças e bandejas que ainda não existem
cd "$(dirname "$0")/.."; mkdir -p build
B="blender -b --factory-startup --python-exit-code 1 -P"; [[ " $* " == *" --novos "* ]] && N=--novos
($B tools/blender/blocks.py -- $N > build/b.log 2>&1; echo "peças $?") &
for i in 0 1 2 3; do ($B tools/blender/trays.py -- $i 4 $N > build/t$i.log 2>&1; echo "bandejas $i: $?") & done
[ -n "$1" ] || ($B tools/blender/icons.py -- coin hammer magnet freeze star logo app app_fg app_bg > build/i.log 2>&1; echo "ícones $?") &
wait
grep -h QUEBRADA build/t?.log
