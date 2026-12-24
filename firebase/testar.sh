#!/usr/bin/env bash
# Testa a conta, os presentes e as regras contra o emulador, sem tocar no projeto de verdade.
#   firebase/testar.sh         regras, sincronização e presentes
#   firebase/testar.sh telas   passa pelas telas da conta e salva imagens em build/shots
# Pede o firebase-tools (FIREBASE=caminho) e Java 25 ou mais novo (JAVA_HOME=pasta).
set -euo pipefail
cd "$(dirname "$0")"
FIREBASE=${FIREBASE:-$(command -v firebase || echo ~/.local/share/firebase-cli/node_modules/.bin/firebase)}
export JAVA_HOME=${JAVA_HOME:-$(ls -d /usr/lib/jvm/java-*-openjdk | sort -V | tail -1)}; export PATH=$JAVA_HOME/bin:$PATH
run="godot --headless --audio-driver Dummy -s tests/cloud.gd -- --emu"; [ "${1:-}" != telas ] || run="godot --audio-driver Dummy --path . --disable-vsync -- --demo=account --emu"
exec "$FIREBASE" emulators:exec --only auth,firestore --project desmonta-jogo "cd .. && timeout 100 $run </dev/null"
