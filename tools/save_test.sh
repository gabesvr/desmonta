#!/bin/bash
# Joga metade da fase, mata o jogo sem aviso (kill -9), abre de novo e confere que continua igual.
# Usa uma pasta de dados temporária: não toca no progresso de quem estiver jogando.
cd "$(dirname "$0")/.."; n=${1:-45}; T=$(mktemp -d); mkdir -p build
hyprctl eval 'hl.window_rule({ name = "desmonta-teste2", match = { class = "^(Desmonta!)$" }, workspace = "9 silent", float = true, size = "432 936", no_initial_focus = true })' >/dev/null 2>&1
run() { XDG_DATA_HOME=$T exec timeout -s KILL 110 godot --audio-driver Dummy --resolution 540x1170 --fixed-fps 60 --disable-vsync -- --demo=$1 --save; }
run half$n > build/half$n.log 2>&1 & p=$!
for i in $(seq 200); do grep -q PAROU build/half$n.log && break; kill -0 $p 2>/dev/null || break; sleep .3; done
pkill -KILL -P $p; kill -9 $p 2>/dev/null; wait $p 2>/dev/null
( run cont ) > build/cont$n.log 2>&1
grep -hE "PAROU|LAST|VOLTOU|FASE|DEPOIS|ERROR" build/half$n.log build/cont$n.log
a=$(grep -oP 'PAROU \K\w+' build/half$n.log); b=$(grep -oP 'VOLTOU \K\w+' build/cont$n.log)
rm -r "$T"; [ -n "$a" ] && [ "$a" = "$b" ] && grep -q "venceu=true" build/cont$n.log && echo "save fase $n: ok" || { echo "save fase $n: FALHOU"; exit 1; }
