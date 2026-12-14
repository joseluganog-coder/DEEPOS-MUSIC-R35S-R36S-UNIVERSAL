#!/bin/bash
ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 1
export DEEPMUSIC_MUSIC="$ROOT/music"
BASE="$ROOT/ports/deepmusic"
[ -f "$BASE/launch.sh" ] || exit 1
exec /bin/sh "$BASE/launch.sh" "$DEEPMUSIC_MUSIC/STOP.music"
