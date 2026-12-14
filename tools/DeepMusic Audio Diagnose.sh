#!/bin/bash
ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 1
exec > "$ROOT/deepmusic-audio-diagnostic.txt" 2>&1
id; uname -a; echo "HOME=$HOME"; env | grep -E '^(ALSA|SDL_AUDIO)' || true
cat /proc/asound/cards /proc/asound/pcm
aplay -l; aplay -L
for f in /etc/asound.conf "$HOME/.asoundrc" /proc/asound/card*/pcm*p/sub*/status; do echo "=== $f"; cat "$f" 2>/dev/null; done
ps -ef | grep -Ei 'deepmusic|deepaudio|worker.sh|drastic|ppsspp'
command -v fuser >/dev/null && fuser -v /dev/snd/*
cat "$ROOT/music/music-log.txt" 2>/dev/null
