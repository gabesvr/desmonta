#!/bin/bash
# Gerador de fases: tools/fases.sh DE ATÉ [SORTE]     ex.: tools/fases.sh 82 82 7
# Sorteia, resolve e só aceita fase com solução; depois põe no jogo com as peças e bandejas 3D.
# SORTE é um número qualquer: outro número, outras fases. O que cada fase tem está em levels/receita.txt (41 a 130).
# SEGUNDOS=12 por fase, quatro fases por vez.
cd "$(dirname "$0")/.."; [ "$1" -ge 41 ] && [ "$2" -le 130 ] || { echo "uso: tools/fases.sh DE ATÉ [SORTE], de 41 a 130"; exit 2; }
rm -rf build/fases; mkdir -p build/fases; g++ -O3 -march=native -std=c++20 -pthread tools/gen.cpp -o build/gen || exit 1
for ((n=$1; n<=$2; n++)); do
	while [ "$(jobs -r | wc -l)" -ge 4 ]; do wait -n; done
	THREADS=3 SORTE=${3:-0} ./build/gen "${SEGUNDOS:-12}" receita levels/receita.txt $n > build/fases/$n.json 2> build/fases/$n.log &
done; wait
for ((n=$1; n<=$2; n++)); do grep -q movs build/fases/$n.log || { echo "a fase $n não saiu, fica a de antes: $(tail -1 build/fases/$n.log)"; rm -f build/fases/$n.json; }; done
tools/juntar.sh > /dev/null && tools/curva.sh $1 $2 && tools/assets.sh --sem-icones && godot --headless --import > build/import.log 2>&1
echo "Confira: godot --headless -s tests/run.gd e tests/hints.gd"
