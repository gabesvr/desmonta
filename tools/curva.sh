#!/bin/bash
# A dificuldade tem de subir sempre: tools/curva.sh DE ATÉ   reprova fase nova abaixo do piso.
# Dificuldade = arrastes + arrumações + 2 x maior sequência de arrumações sem nenhuma saída (71 a 80 têm média 120).
# Piso: 120 na 81, subindo até 220 na 200, sem fase leve. Desafios (90, 100, ...) 15% acima: a 200 pede 253.
cd "$(dirname "$0")/.."; bad=0
for ((n=$1; n<=$2; n++)); do f=levels/novas/$n.json; [ -f $f ] || { echo "$n FALTA"; bad=1; continue; }
	r=$(jq -r --argjson n $n '(reduce .sol[] as $x ({p:0,m:0,c:0}; if $x[3]<0 then .p+=1|.c+=1|.m=([.m,.c]|max) else .c=0 end)) as $r | (.sol|length) as $s | ($s+$r.p+2*$r.m) as $d
		| (120+($n-81)*100/119) as $b | (if $n%10==0 then $b*1.15 else $b end|round) as $min
		| "\($n) dificuldade \($d) piso \($min) arrastes \($s) pecas \(.blocks|length) \(if $d<$min then "FACIL DEMAIS" else "ok" end)"' $f)
	echo "$r"; [[ $r == *FACIL* ]] && bad=1; done; exit $bad
