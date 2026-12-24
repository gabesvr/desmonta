#!/usr/bin/env bash
# Empacota um item feito para uma pessoa num arquivo .presente, que o painel envia.
#   tools/presente.sh presentes/ceu_da_ana     cria presentes/ceu_da_ana.presente
# A pasta tem ficha.json ({"kind", "id", "name", "look"}, campos em scripts/made.gd) e os arquivos
# pelo nome do lugar: img, sky, table, fall (.webp ou .png) e song (.ogg, .mp3 ou .wav), até 900 KB cada.
# presentes/ não vai para o GitHub.
set -euo pipefail
d=${1:?Diga a pasta do presente}; d=${d%/}
out=$(jq -ce '{kind, id, name, look: (.look // {}), files: {}} | select((.kind | IN("theme", "hat", "fx", "song")) and (.id | test("^[a-z0-9_]{1,40}$")) and (.name | length <= 40))' "$d/ficha.json") || { echo "ficha.json precisa de kind, id e name." >&2; exit 1; }
for f in "$d"/*.{webp,png,ogg,mp3,wav}; do
  [ -f "$f" ] || continue
  [ "$(stat -c %s "$f")" -le 900000 ] || { echo "$f passa de 900 KB." >&2; exit 1; }
  n=$(basename "$f"); out=$(jq -c --arg k "${n%.*}" --rawfile v <(base64 -w0 "$f") '.files[$k] = $v' <<<"$out")
done
printf '%s\n' "$out" > "$d.presente"; echo "$d.presente"
