#!/bin/bash
# Joga sozinho as telas/fases pedidas, com capturas em build/shots. Ex.: tools/shots.sh home 5,select
cd "$(dirname "$0")/.."
hyprctl eval 'hl.window_rule({ name = "desmonta-teste2", match = { class = "^(Desmonta!)$" }, workspace = "9 silent", float = true, size = "432 936", no_initial_focus = true })' >/dev/null
for g in "$@"; do timeout 110 godot --audio-driver Dummy --resolution 540x1170 --fixed-fps 60 --disable-vsync $GODOT_EXTRA -- --demo=$g 2>&1 | grep -vE "^(Godot|Vulkan|OpenGL|$)" & done; wait
