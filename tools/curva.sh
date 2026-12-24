#!/bin/bash
# Nenhuma fase pode ser impossível: tools/curva.sh [DE ATÉ]   reprova quem passa do teto de arrumações seguidas sem sair peça.
# Teto: 4 até a 80, 5 da 81 em diante; desafios (50, 60, ...) um a mais.
cd "$(dirname "$0")/.."
jq -r --argjson a "${1:-41}" --argjson b "${2:-130}" 'to_entries[] | select(.key+1>=$a and .key+1<=$b) | (.key+1) as $n | .value as $l
	| (reduce $l.sol[] as $x ({p:0,m:0,c:0}; if $x[3]<0 then .p+=1|.c+=1|.m=([.m,.c]|max) else .c=0 end)) as $r | ((if $n>80 then 5 else 4 end)+(if $n%10==0 then 1 else 0 end)) as $t
	| "\($n) \($l.w)x\($l.h) pecas \($l.blocks|length) arrastes \($l.sol|length) arrumar \($r.p) seguidas \($r.m) \(if $r.m>$t then "DIFICIL DEMAIS" else "ok" end)"' levels/levels.json | tee build/curva.txt
! grep -q DIFICIL build/curva.txt
