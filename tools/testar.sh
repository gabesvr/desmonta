#!/bin/bash
# Todos os testes ao mesmo tempo, sem som e sem janela; só mostra o resumo e os erros. Termina com 1 se algum falhar.
cd "$(dirname "$0")/.."; L=$(mktemp -d); trap 'rm -rf $L' EXIT
t() { local o=$L/$1-$2.log; timeout 170 godot --audio-driver Dummy --headless -s tests/$1.gd -- "${@:2}" > $o 2>&1; local e=$?; grep -E "falhas|erros,|FASE|FALH|SCRIPT ERROR" $o; [ $e = 0 ] || { echo "$1 ${*:2} saiu $e"; touch $L/ruim; }; }
t run 1 80 & t run 81 130 & t run 131 180 &
t hints 1 60 & t hints 61 95 & t hints 96 115 & t hints 116 130 & t hints 131 148 & t hints 149 158 & t hints 159 170 & t hints 171 180 &
t shop & t update & t cloud & wait; t songs; [ ! -f $L/ruim ]
