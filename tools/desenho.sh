#!/bin/bash
# Fases desenhadas à mão: tools/desenho.sh DE ATÉ   confere levels/antigas/desenhos/N.fase e grava levels/antigas/json/N.json com a bandeja 3D
#   SEM_BANDEJA=1 só confere (rápido, para ajustar o desenho)
cd "$(dirname "$0")/.."; mkdir -p build levels/antigas/json; [ build/conferir -nt tools/conferir.cpp ] && [ build/conferir -nt tools/gen.cpp ] || g++ -O2 -std=c++20 -pthread tools/conferir.cpp -o build/conferir || exit 1
bad=0; for ((n=$1; n<=$2; n++)); do [ -f levels/antigas/desenhos/$n.fase ] || { echo "falta $n"; bad=1; continue; }
	echo "--- $n $(sed -n 's/^nome //p' levels/antigas/desenhos/$n.fase)"; if timeout 60 build/conferir levels/antigas/desenhos/$n.fase > build/d_$n.json; then jq -c . build/d_$n.json > levels/antigas/json/$n.json; else bad=1; rm -f levels/antigas/json/$n.json; fi; done 2>&1
# mapas iguais, também virados no espelho
for f in levels/antigas/json/*.json; do jq -r --arg f "$(basename $f .json)" '(.cells|join("/")) as $a|(.cells|map(explode|reverse|implode)|join("/")) as $b|([$a,$b]|min)+" "+$f' $f; done 2>/dev/null | cat - <(jq -r 'to_entries[]|(.value.cells|join("/")) as $a|(.value.cells|map(explode|reverse|implode)|join("/")) as $b|([$a,$b]|min)+" \(.key+1)"' <(jq '.[:80]' levels/levels.json)) | sort | awk '{if($1==m&&($2>80||q>80))print "MAPA REPETIDO: fases " q " e " $2; m=$1; q=$2}'
[ -n "$SEM_BANDEJA" ] || blender -b --factory-startup --python-exit-code 1 -P tools/blender/trays.py -- 0 1 --fases $1 $2 | grep BANDEJA
exit $bad
