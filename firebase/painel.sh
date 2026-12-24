#!/usr/bin/env bash
# Abre o painel de presentes no navegador.
exec xdg-open "$(cd "$(dirname "$0")" && pwd)/painel.html"
