#!/usr/bin/env bash
# Dá, tira ou lista presentes. Passa pelas mesmas regras do jogo: quem manda é a conta de administrador.
#   firebase/presente.sh pessoa@exemplo.com theme/aurora "Feito para você"
#   firebase/presente.sh --remover pessoa@exemplo.com theme/aurora
#   firebase/presente.sh --listar pessoa@exemplo.com
#   firebase/presente.sh --criar-admin      cria a conta de administrador (uma vez)
set -euo pipefail
KEY=AIzaSyAn_DK0RYXGMRyP775Md1cLm-CJLvIsnTQ
AUTH=${DESMONTA_AUTH:-https://identitytoolkit.googleapis.com/v1/accounts:}
DB=${DESMONTA_DB:-https://firestore.googleapis.com/v1/}
DOCS=projects/desmonta-jogo/databases/\(default\)/documents
die() { echo "$1" >&2; exit 1; }
uso() { sed -n '3,6s/^# *//p' "$0"; exit 1; }

cmd=dar; case "${1:-}" in --remover) cmd=remover; shift;; --listar) cmd=listar; shift;; --criar-admin) cmd=admin; shift;; -*|"") uso;; esac
if [ $cmd != admin ]; then
  mail=$(tr '[:upper:]' '[:lower:]' <<<"${1:-}"); [[ $mail == *@*.* ]] || uso
fi
if [ $cmd = dar ] || [ $cmd = remover ]; then
  item=${2:-}; [[ $item =~ ^(theme|hat|fx|song)/[a-z0-9_]{1,40}$ ]] || die "Item no formato tipo/id. Tipos: theme, hat, fx, song."
  kind=${item%/*}; id=${item#*/}
fi
if [ $cmd = dar ]; then
  grep "^	\"$kind\":" -A4 "$(dirname "$0")/../scripts/shop.gd" | sed '1!{/^	"/,$d}' | grep -q "\"id\": \"$id\"" || die "O item $item não existe em scripts/shop.gd."
fi

# senha e token entram por stdin ou descritor, nunca na linha de comando (apareceriam no ps)
read -rp "E-mail do administrador: " a_mail
if [ $cmd = admin ]; then   # conta separada da de jogador: nome@ vira nome+admin@, que cai na mesma caixa no Gmail
  [[ $a_mail == *@*.* ]] || die "Digite um e-mail."
  [[ $a_mail == *+admin@* ]] || a_mail="${a_mail%@*}+admin@${a_mail##*@}"
  echo "A conta de administrador será: $a_mail"
fi
read -rsp "Senha: " a_pass || die "Sem senha."; echo
while [ $cmd = admin ] && [ ${#a_pass} -lt 14 ]; do read -rsp "Curta demais: use 14 letras ou mais. Senha nova: " a_pass || die "Sem senha."; echo; done
login() { printf '%s\n%s\n' "$a_mail" "$a_pass" | jq -Rn '{email:input,password:input,returnSecureToken:true}' | curl -sS "$AUTH$1?key=$KEY" -H 'Content-Type: application/json' -d @-; }
if [ $cmd = admin ]; then
  r=$(login signUp); uid=$(jq -r '.localId // empty' <<<"$r"); [ -n "$uid" ] || die "Não criou: $(jq -r .error.message <<<"$r")"
  echo "Conta criada. Falta marcar como administrador: crie no Firestore o documento admins/$uid"; exit
fi
r=$(login signInWithPassword); tok=$(jq -r '.idToken // empty' <<<"$r"); [ -n "$tok" ] || die "Não entrou: $(jq -r .error.message <<<"$r")"
api() { curl -sS --globoff -K <(printf 'header = "Authorization: Bearer %s"\n' "$tok") -H 'Content-Type: application/json' "$@"; }
falha() { local m; m=$(jq -r 'if type=="array" then .[0] else . end | .error.status // empty' <<<"$1"); [ -z "$m" ] || die "Recusado: $m"; }

r=$(jq -n --arg m "$mail" '{structuredQuery:{from:[{collectionId:"accounts"}],where:{fieldFilter:{field:{fieldPath:"email"},op:"EQUAL",value:{stringValue:$m}}},limit:2}}' | api "$DB$DOCS:runQuery" -d @-)
falha "$r"; mapfile -t ids < <(jq -r '.[].document.name // empty | split("/")|last' <<<"$r")
[ ${#ids[@]} = 1 ] || die "Nenhuma conta com esse e-mail confirmado. A pessoa precisa confirmar o e-mail e abrir o jogo."
base=$DOCS/gifts/${ids[0]}/items
case $cmd in
  dar) r=$(jq -n --arg k "$kind" --arg i "$id" --arg m "${3:-}" --arg t "$(date -u +%FT%TZ)" '{fields:{kind:{stringValue:$k},id:{stringValue:$i},msg:{stringValue:$m},at:{timestampValue:$t}}}' | api -X PATCH "$DB$base/${kind}_$id" -d @-); falha "$r"; echo "Presente enviado: $item";;
  remover) r=$(api -X DELETE "$DB$base/${kind}_$id"); falha "$r"; echo "Presente retirado: $item";;
  listar) r=$(api "$DB$base?pageSize=300"); falha "$r"; jq -r '.documents[]?.fields | "\(.kind.stringValue)/\(.id.stringValue)  \(.at.timestampValue)  \(.msg.stringValue // "")"' <<<"$r";;
esac
