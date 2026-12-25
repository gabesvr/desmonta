#!/bin/bash
# Exporta as três plataformas de uma cópia limpa para build/vX, já empacotadas. A versão vem de project.godot.
cd "$(dirname "$0")/.."; R=$PWD; v=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot); O=$R/build/v$v; T=$(mktemp -d); trap 'rm -rf $T' EXIT; mkdir -p $O/Windows $O/Linux
e() { mkdir $T/$1; rsync -a --exclude .git --exclude .claude --exclude build --exclude presentes --exclude override.cfg --exclude 'CLAUDE*.md' $R/ $T/$1/
	timeout 170 godot --headless --path $T/$1 --$2 $1 $3 > $O/$1.log 2>&1; echo "$1 saiu $?"; grep -E "^ERROR|SCRIPT ERROR" $O/$1.log | grep -v "resources still" | head -3; }
e Android export-debug $O/Desmonta-$v.apk &
(e Windows export-release $O/Windows/Desmonta.exe; cd $O/Windows && bsdtar --format zip --options zip:compression=deflate -cf ../Desmonta-$v-windows.zip Desmonta.exe) &
(e Linux export-release $O/Linux/Desmonta.x86_64; tar czf $O/Desmonta-$v-linux.tar.gz -C $O/Linux Desmonta.x86_64) & wait; ls -la $O/Desmonta-*
