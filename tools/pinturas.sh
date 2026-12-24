#!/usr/bin/env bash
# Prepara as pinturas dos temas: recorte, cor e sentido das pinceladas, em assets/art.
#   tools/pinturas.sh pasta     com estrelada, rodano, amendoeira, trigo e onda em .jpg
# Todas em domínio público: Van Gogh (Wikimedia Commons, Google Art Project; Trigo no Met, CC0) e Hokusai (Met, CC0).
set -euo pipefail
in=$(realpath "$1"); cd "$(dirname "$0")/.."; mkdir -p assets/art build; cc -O2 -o build/pincel tools/pincel.c -lm
one() { # nome, recorte em milésimos, recorte da miniatura em pontos, ajustes de cor
	local n=$1 cut=$2 mini=$3; shift 3; local W H cw ch cx cy; read -r W H < <(magick identify -format '%w %h\n' "$in/$n.jpg"); IFS='x+' read -r cw ch cx cy <<<"$cut"
	magick "$in/$n.jpg" -crop "$((W*cw/1000))x$((H*ch/1000))+$((W*cx/1000))+$((H*cy/1000))" +repage -resize 1792x2048! "$@" -strip "build/$n.ppm"
	magick "build/$n.ppm" -resize 36% ppm:- | build/pincel | magick ppm:- "assets/art/${n}_fluxo.png"   # menor: lê a pincelada, não a trama da tela
	magick "build/$n.ppm" -quality 90 "assets/art/$n.webp"; magick "build/$n.ppm" -crop "$mini" +repage -resize 128x128! "assets/art/${n}_mini.webp"
}
one estrelada 960x960+20+15 900x900+560+130 -modulate 106,112 & one rodano 980x980+10+10 900x900+500+560 -gamma 1.45 -modulate 106,118 & one amendoeira 980x980+10+10 700x700+200+500 -modulate 104,112 &
one trigo 910x890+50+55 1000x1000+780+300 -gamma 1.08 -modulate 104,116 & one onda 985x980+8+10 1000x1000+200+150 -modulate 103,108 & wait
ls -la assets/art
