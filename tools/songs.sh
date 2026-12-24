#!/bin/bash
# Passa as músicas de vitória de build/songs para assets/songs, todas no mesmo volume.
cd "$(dirname "$0")/.."; mkdir -p assets/songs
for f in build/songs/*.wav; do ffmpeg -v error -y -i "$f" -af "highpass=f=35,loudnorm=I=-16:TP=-1.5:LRA=11,aresample=44100" -ac 1 -c:a libvorbis -q:a 5 "assets/songs/$(basename "${f%.wav}").ogg"; done
