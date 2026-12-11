#!/bin/bash
BASE=$(cd "$(dirname "$0")/deepmusic" && pwd) || exit 1
export DEEPMUSIC_ARKOS=1
ROMROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 1
export DEEPMUSIC_MUSIC="$ROMROOT/music"
export DEEPMUSIC_EXTRA="$ROMROOT/bgmusic"
chmod +x "$BASE/deepmusic.bin" "$BASE/deepaudio.bin" 2>/dev/null || true
exec /bin/sh "$BASE/launch.sh" "$DEEPMUSIC_MUSIC/00-DeepMusic.music"
